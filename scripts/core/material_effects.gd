class_name MaterialEffects
## Reine Wirkung der Materialien (siehe DieMaterial). Ein Material sitzt auf
## EINER Seite und wirkt nur, wenn die Seite oben liegt UND zur Kombination
## gehört. Materialien wirken NUR über die genommene Kombination - verworfene
## und gefumbelte Würfel lösen nichts aus. Zwei Aufrufpunkte: Wertungs-Boni
## (base_bonus/mult_bonus, auch in Vorschau/Farkle-Vergleich) und Nehmen-Effekte
## (apply_take_effects, einmal beim echten Nehmen).
## values/materials sind parallele Arrays je Wurf-Slot.
##
## STUFEN: jedes Material steht in Stufe 1 bis DieMaterial.MAX_LEVEL; jede Stufe ist ihre
## reine Formel, ohne Mindest- oder Höchstwert. „Augen“ ist der Wert, mit dem die Zündung beginnt.

## Gold zahlt Ziffern der Augen (Einer; Einer + Zehner; Quersumme); der Goldschmied legt auf jede Stufe drauf.
const GOLDSMITH_BONUS := 3

## Rubin: Mult je Stufe 1 und 2, Stufe 3 die Augen (Blutdiamant legt die Augen dazu, bis BLOOD_DIAMOND_CAP).
const RUBY_MULTS := [4, 10]
const BLOOD_DIAMOND_CAP := 10

## Bernstein: +20 + Augen, 10 × Augen, Augen²; das Bernsteinzimmer legt +30 auf jede Stufe.
const AMBER_BASE := 20
const AMBER_ROOM_SURPLUS := 30
const AMBER_EYE_FACTOR := 10

## Knochen wächst +3, dann 10 % und 20 % (aufgerundet) - je Auslösung am schon veränderten Wert.
const BONE_GROWTH := 3
const BONE_GROWTH_PERCENTS := [10, 20]

## Glas kritet ×2, ×3, × höchste Ziffer und schrumpft in jeder Stufe um 20 % (aufgerundet, mind. 1).
const GLASS_CRITS := [2, 3]
const GLASS_SHRINK_PERCENT := 20

## Glasbläserpfeife: Glas schrumpft weiter, aber nie unter diesen Wert.
const GLASSBLOWER_LUNG_FLOOR := 6

## So viel nimmt der Stickstoff einem Augen-Verlust mindestens.
const LOSS_SHIELD := 3

## Kupfer speist je Zündung Energie; was über den Speicher hinausläuft, verfällt.
const COPPER_ENERGY := [1, 2, 3]

## Quarz: weitere Auslösungen auf der Seiten-Achse je Stufe.
const QUARTZ_ACTIVATIONS := [1, 2, 3]

## Ab dieser Stufe wirkt der Härteofen.
const KILN_LEVEL := 3

## Bericht der Nehmen-Effekte für die UI.
class TakeReport:
	extends RefCounted

	var money: int = 0
	## Geld, das EINZELNE Zündungen erzeugt haben (Goldseiten, Essenz-Geld). Es
	## steckt NICHT in money: die Zähl-Zeremonie zahlt es im Moment der Zündung,
	## der Zug meldet es nur noch als Summe (siehe plan_activation_money).
	var activation_money: int = 0
	## Trinkgeld der Krits (Trinkgeldglas). Wie das Zündungs-Geld nur GEMELDET:
	## die Zeremonie zahlt es an jedem Einschlag, und nur sie kennt die Krits -
	## der Aufrufer trägt die Summe aus der Schrittliste ein.
	var tip_money: int = 0
	## Energie, die der Tscherenkow-Krit verbrannt hat. Wie tip_money nur
	## GEMELDET: nur die Schrittliste kennt die Schläge, der Aufrufer trägt die
	## Summe ein und bucht sie negativ.
	var energy_spent: int = 0
	## Energie aus Kupfer-Seiten - JE ZÜNDUNG, darum getrennt von energy
	## (GameRun.book_copper_energy bucht sie).
	var copper_energy: int = 0
	## Slots, deren Kupfer gezündet hat - je Eintrag eine Zündung.
	var copper: Array[int] = []
	var grown: Array[int] = []  # Slots, deren Seite gewachsen ist (Knochen/Helium)
	var shrunk: Array[int] = []  # Slots, deren Seite geschrumpft ist (Glas)
	## Materiallose Würfel dieser Hand - der Neonmarker schreibt sie als Etappen-
	## zähler fort (GameRun bucht, der Bericht meldet nur).
	var bare_dice: int = 0
	## Die Hintergrundstrahlung hat auch Ablage-Würfel wachsen lassen. Sie haben
	## keinen Grubenslot, also kann nur eine Flagge davon erzählen.
	var discard_grown: bool = false

	## Das GESAMTE Geld des Zuges - die Zeremonie zahlt activation_money je
	## Zündung und tip_money je Krit, der Zug bucht money am Ende. Für Bilanzen
	## und Tests.
	func total_money() -> int:
		return money + activation_money + tip_money

## WÜRFEL-Achse des Slots i: wie oft der ganze Würfel antritt. Der Essenz-Faktor
## ist der einzige Faktor, alles andere addiert - die Echo-Kammer auf echo_slot,
## extra aus der Zählreihenfolge (Sauerstoff/Sonnenwind, die nur der Aufrufer
## kennt). scored_count = Zahl der gewerteten Würfel, für das Sechserpack.
## tail_slot = Schluss der Zählreihenfolge (Rücklicht), Gegenstück zu echo_slot.
## in_combination = dieser Slot gehört zur KOMBINATION (nicht bloß zur gewerteten
## Menge). chip_parts/combo_head/
## combo_tail: die Steckplätze der Kombination und Kopf/Schluss ihrer Würfel in der
## Zählreihe (Relais, Endstufe) - JEDER Aufrufer reicht sie mit.
static func die_trigger_count(i: int, charm_ids: Array[String], echo_slot: int = -1, essence_ids: Array[String] = [], at_boss: bool = false, extra: int = 0, scored_count: int = 0, tail_slot: int = -1, in_combination: bool = false, chip_parts: Array = [], combo_head: int = -1, combo_tail: int = -1, paths: Dictionary = {}) -> int:
	var count := EssenceEffects.activation_factor_of(essence_ids, charm_ids, at_boss, paths)
	if i == echo_slot:
		count += CharmEffects.echo_retriggers(charm_ids, paths)
	if i == tail_slot:
		count += CharmEffects.tail_retriggers(charm_ids)
	count += CharmEffects.full_hand_retriggers(charm_ids, scored_count, paths)
	count += ComboPartEffects.die_retriggers(chip_parts, i, combo_head, combo_tail, in_combination)
	return maxi(1, count + extra)

## SEITEN-Achse: wie oft die obere Seite je Würfel-Trigger zündet. Rein additiv -
## Retrigger-Charms auf value (Hasenpfote & Co.), extra für Quarz samt dem
## weitergegebenen (Runtime). value ist der VERWANDELTE Wert.
static func face_trigger_count(value: int, charm_ids: Array[String], extra: int = 0, _essence_ids: Array[String] = [], paths: Dictionary = {}, sixes: int = 0) -> int:
	return maxi(1, 1 + CharmEffects.retrigger_count(value, charm_ids, paths, sixes) + extra)

## Zündungen der oberen Seite insgesamt: die beiden Achsen MULTIPLIZIEREN sich.
## Eine Quelle für Wertung, Schrittliste und Nehmen-Effekte.
static func total_trigger_count(i: int, charm_ids: Array[String], value: int = 0, echo_slot: int = -1, essence_ids: Array[String] = [], at_boss: bool = false, die_extra: int = 0, face_extra: int = 0, scored_count: int = 0, tail_slot: int = -1, in_combination: bool = false, chip_parts: Array = [], combo_head: int = -1, combo_tail: int = -1) -> int:
	return die_trigger_count(i, charm_ids, echo_slot, essence_ids, at_boss, die_extra, scored_count, tail_slot, in_combination, chip_parts, combo_head, combo_tail) \
		* face_trigger_count(value, charm_ids, face_extra, essence_ids)

## Härteofen: die AUSZAHLUNG einer Seite der Stufe 3 läuft zweimal - Basis, Mult,
## Geld, Wachstum und die Auslösungen des Quarz. Die KOSTEN bleiben einfach (das Glas frisst sich weiter im
## alten Tempo); der Krit wird zweimal geschlagen, nie quadriert.
static func payoff_repeats(level: int, charm_ids: Array[String]) -> int:
	return 2 if level >= KILN_LEVEL and charm_ids.has(Charm.KILN) else 1

## Basis-Bonus EINER Auslösung des Slots i - nur der Träger, ohne die Augen der Zählung.
static func base_bonus_once(i: int, materials: Array[String], charm_ids: Array[String], level: int = 1, face_value: int = 0) -> float:
	return base_once_for(materials[i] if i < materials.size() else "", charm_ids, level, face_value)

## Wie base_bonus_once, aber direkt über die Material-id - so feuern auch
## Glieder (fremde Seite) über dieselbe Tabelle. Float: Augen² sprengt sonst int.
static func base_once_for(face_material: String, charm_ids: Array[String], level: int = 1, face_value: int = 0) -> float:
	if face_material != DieMaterial.AMBER:
		return 0.0
	var room := AMBER_ROOM_SURPLUS if charm_ids.has(Charm.AMBER_ROOM) else 0
	var eyes := float(maxi(0, face_value))
	var pay := float(AMBER_BASE) + eyes
	if level >= 3:
		pay = eyes * eyes
	elif level == 2:
		pay = float(AMBER_EYE_FACTOR) * eyes
	return (pay + float(room)) * float(payoff_repeats(level, charm_ids))

## Mult-Bonus EINER Auslösung des Slots i (nur Rubin addiert).
static func mult_bonus_once(i: int, values: Array[int], materials: Array[String], charm_ids: Array[String], level: int = 1) -> int:
	return mult_once_for(materials[i] if i < materials.size() else "", values[i], charm_ids, level)

## Wie mult_bonus_once über die Material-id; value ist die feuernde Augenzahl
## (beim Glied die der Zielseite). Der Blutdiamant legt die Augen EINMAL drauf, nie je Exemplar.
static func mult_once_for(face_material: String, value: int, charm_ids: Array[String], level: int = 1) -> int:
	if face_material != DieMaterial.RUBY:
		return 0
	return (_ruby_mult(level, value) + diamond_mult(value, charm_ids)) * payoff_repeats(level, charm_ids)

## Aufschlag des Blutdiamanten auf eine Rubin-Auslösung, je nach Ausbau.
static func diamond_mult(value: int, charm_ids: Array[String]) -> int:
	if charm_ids.has(CharmWay.DIAMOND_EYES):
		return maxi(0, value) * CharmWay.value(CharmWay.DIAMOND_EYES)
	var owned := charm_ids.has(Charm.BLOOD_DIAMOND) or charm_ids.has(CharmWay.DIAMOND_CRIT)
	return mini(value, BLOOD_DIAMOND_CAP) if owned else 0

## Material-Krit EINER Auslösung: nur Glas kritet, in jeder Stufe. 1 = kein Krit;
## ein Faktor unter ×2 ist keiner (Stufe 3 mit höchster Ziffer 1, oder 0 Augen).
static func mult_crit_once_for(face_material: String, value: int, _charm_ids: Array[String], level: int) -> float:
	if face_material != DieMaterial.GLASS:
		return 1.0
	var factor := highest_digit(value) if level >= 3 else int(GLASS_CRITS[clampi(level, 1, 2) - 1])
	return float(factor) if factor > 1 else 1.0

## Material-Infos eines Slots (Form wie DiceScoring.CTX_MATERIAL_LEVELS).
static func level_of(levels: Dictionary, slot: int) -> Dictionary:
	return levels.get(slot, {})

## Stufe aus einem solchen Eintrag - ohne Eintrag gilt 1.
static func level_in(info: Dictionary) -> int:
	return int(info.get("level", 1))

## Weitere Seiten-Auslösungen aus dem Material der Seite (Quarz), Härteofen eingerechnet.
static func quartz_activations(face_material: String, level: int, charm_ids: Array[String] = []) -> int:
	if face_material != DieMaterial.QUARTZ or level <= 0:
		return 0
	return int(QUARTZ_ACTIVATIONS[clampi(level, 1, QUARTZ_ACTIVATIONS.size()) - 1]) * payoff_repeats(level, charm_ids)

## Additiver Rubin-Mult je Stufe; Stufe 3 sind die Augen.
static func _ruby_mult(level: int, value: int) -> int:
	if level >= 3:
		return maxi(0, value)
	return int(RUBY_MULTS[clampi(level, 1, 2) - 1])

# --- Ziffern der Augen (Gold, Glas) ----------------------------------------------

static func last_digit(value: int) -> int:
	return absi(value) % 10

static func tens_digit(value: int) -> int:
	return (absi(value) / 10) % 10

static func digit_sum(value: int) -> int:
	var rest := absi(value)
	var total := 0
	while rest > 0:
		total += rest % 10
		rest /= 10
	return total

static func highest_digit(value: int) -> int:
	var rest := absi(value)
	var best := 0
	while rest > 0:
		best = maxi(best, rest % 10)
		rest /= 10
	return best

# --- Wertwandel zwischen den Aktivierungen -------------------------------------
# Knochen wächst und Glas schrumpft ZWISCHEN den Auslösungen eines Zuges: die
# zweite Aktivierung zählt schon den gewachsenen Wert. Weil apply_take_effects
# dieselbe Rechnung dauerhaft in die Def schreibt, MUSS beides über diese
# Helfer laufen - sonst zeigt die Wertung eine andere Zahl als der Würfel.

## Knochenleim legt +3 auf den Wachstumsschritt - einmalig, nicht je Exemplar.
const BONE_GLUE_SURPLUS := 3

## Wachstumsschritt einer Knochen-Seite; der Knochenleim legt seinen Aufschlag auf
## jede Stufe drauf, nie als Faktor auf sie.
static func bone_growth_step(value: int, level: int, charm_ids: Array[String]) -> int:
	return _bone_step(value, level) + (BONE_GLUE_SURPLUS if charm_ids.has(Charm.BONE_GLUE) else 0)

## Knochenmark verlängert nicht den Schritt, sondern die Zahl der Auslösungen -
## flach eine zusätzliche, egal wie viele Exemplare im Dock stehen.
static func bone_trigger_count(charm_ids: Array[String]) -> int:
	return 2 if charm_ids.has(Charm.BONE_MARROW) else 1

## Glasbläserpfeife hebt nur den Boden - geschrumpft wird weiter.
static func glass_floor_for(charm_ids: Array[String]) -> int:
	var glass_floor := EtchingEffects.MIN_FACE_VALUE
	if charm_ids.has(Charm.GLASSBLOWER_LUNG):
		glass_floor = maxi(glass_floor, GLASSBLOWER_LUNG_FLOOR)
	return glass_floor

## Wachstum über triggers Auslösungen; ab Stufe 2 rechnet die Seite ihren
## Prozentschritt je Auslösung am schon gewachsenen Wert neu.
static func grow_bone_value(value: int, level: int, charm_ids: Array[String], triggers: int) -> int:
	var result := value
	for _t in triggers:
		result += bone_growth_step(result, level, charm_ids)
	return result

## Schrumpft um step, nie unter floor_value (unveränderter Wert = kein Schritt).
static func shrink_value(value: int, step: int, floor_value: int) -> int:
	var target := maxi(floor_value, value - step)
	return target if target < value else value

## Wertwandel EINER Auslösung: Knochen wächst, Glas schrumpft, Helium hebt die
## obere Seite - dieselbe Folge wie apply_take_effects. Stickstoff (Essenz) mindert
## den Schwund (shielded_loss).
## essence_repeat: wie oft die ESSENZ wirkt (Manometer) - nur ihr Wachstum läuft
## mehrfach, Knochen und Glas bleiben einfach.
## clause_growth: die Kaltverfestigung, ein Knochen auf Zeit - sie legt auf JEDE
## Zündung ihr Auge obendrauf, gleich was sonst auf der Seite sitzt.
static func mutate_value_once(value: int, face_material: String,
		charm_ids: Array[String], level: int = 1, essence_ids: Array[String] = [],
		essence_repeat: int = 1, clause_growth: int = 0, paths: Dictionary = {}) -> int:
	var result := value
	if face_material == DieMaterial.BONE:
		# Härteofen: das Wachstum ist eine Auszahlung und läuft ab Stufe 3 doppelt.
		for _r in payoff_repeats(level, charm_ids):
			result = grow_bone_value(result, level, charm_ids, bone_trigger_count(charm_ids))
	if face_material == DieMaterial.GLASS:
		result = shrink_value(result, shielded_loss(_glass_step(result), essence_ids),
			glass_floor_for(charm_ids))
	# Das Essenz-Wachstum reitet auf dem SCHON gewandelten Wert - der Druckkessel
	# rechnet prozentual, also muss die Zahl stimmen, auf die er fällt.
	for _r in maxi(1, essence_repeat):
		result += EssenceEffects.face_growth_of(essence_ids, charm_ids, result, paths)
	return result + maxi(0, clause_growth)

## Wertwandel EINER Glied-Zündung: wie mutate_value_once, aber OHNE das
## Essenz-Wachstum - ein Glied ist eine fremde Seite, kein Aufblähen der Schale.
## Einzige Quelle, damit Wertung und apply_take_effects nie auseinanderlaufen.
static func mutate_link_value_once(value: int, face_material: String, charm_ids: Array[String], level: int = 1, essence_ids: Array[String] = [], clause_growth: int = 0) -> int:
	var result := value
	if face_material == DieMaterial.BONE:
		for _r in payoff_repeats(level, charm_ids):
			result = grow_bone_value(result, level, charm_ids, bone_trigger_count(charm_ids))
	if face_material == DieMaterial.GLASS:
		result = shrink_value(result, shielded_loss(_glass_step(result), essence_ids),
			glass_floor_for(charm_ids))
	# Die Kaltverfestigung greift auch am Glied - eine gezündete Seite ist eine
	# gezündete Seite.
	return result + maxi(0, clause_growth)

## Der Verlust, der nach dem Stickstoff übrig bleibt: die Hälfte, mindestens LOSS_SHIELD weniger.
static func shielded_loss(loss: int, essence_ids: Array) -> int:
	if not essence_ids.has(Essence.NITROGEN):
		return maxi(0, loss)
	return maxi(0, loss - maxi(LOSS_SHIELD, ceili(loss / 2.0)))

## Ansteckung: was eine Miasma-Seite NACH dieser Zündung an jeden anderen
## gewerteten Würfel abgibt (0 = nichts). Gerechnet auf dem schon gewandelten
## Wert, damit Knochen/Glas zuerst greifen. Der Schutz mindert nur den eigenen
## Verlust, nie die Gabe.
static func miasma_spread_once(value: int, essence_ids: Array[String]) -> int:
	if not EssenceEffects.redistributes_faces_of(essence_ids):
		return 0
	return maxi(0, value / 2)

## Was die Quelle dabei selbst verliert - mit dem Weihrauchfass nichts (der Dunst
## steckt weiter an, ohne dass die Zahl je kleiner wird), sonst gemindert um den Schutz.
static func miasma_self_loss(amount: int, charm_ids: Array[String], essence_ids: Array = []) -> int:
	if charm_ids.has(Charm.CENSER):
		return 0
	return shielded_loss(amount, essence_ids)

## Dieselbe Ansteckung auf die LAUFENDEN Werte einer Hand (Wertung und
## Schrittliste; apply_take_effects läuft die gleiche Rechnung auf den Defs).
## Liefert den verteilten Betrag.
static func spread_miasma_once(running: Array[int], slot: int, scored: Array[int],
		essence_ids: Array[String], charm_ids: Array[String]) -> int:
	if slot < 0 or slot >= running.size():
		return 0
	var amount := miasma_spread_once(running[slot], essence_ids)
	if amount <= 0:
		return 0
	running[slot] -= miasma_self_loss(amount, charm_ids, essence_ids)
	for other in scored:
		if other != slot and other >= 0 and other < running.size():
			running[other] += amount
	return amount

## Bestrahlung auf die LAUFENDEN Werte einer Hand: Schwester der Ansteckung, nur
## ins Positive - der Strahler gibt ab, ohne selbst zu verlieren, und niemand ist
## davor geschützt (Schutz wehrt Verluste ab). repeat = wie oft die Essenz wirkt
## (Manometer). Liefert den je Empfänger gutgeschriebenen Betrag.
static func spread_radon_once(running: Array[int], slot: int, scored: Array[int],
		essence_ids: Array[String], charm_ids: Array[String], repeat: int = 1) -> int:
	var amount := EssenceEffects.radon_eye_gift(essence_ids, charm_ids) * maxi(1, repeat)
	if amount <= 0:
		return 0
	for other in scored:
		if other != slot and other >= 0 and other < running.size():
			running[other] += amount
	return amount

## Endwert der oberen Seite nach activations Auslösungen - genau der Wert, den
## apply_take_effects in die Def schreibt (per Test abgesichert).
static func value_after_activations(value: int, activations: int, face_material: String,
		charm_ids: Array[String], level: int = 1, essence_ids: Array[String] = [],
		essence_repeat: int = 1, clause_growth: int = 0, paths: Dictionary = {}) -> int:
	var result := value
	for _a in maxi(0, activations):
		result = mutate_value_once(result, face_material, charm_ids, level, essence_ids,
			essence_repeat, clause_growth, paths)
	return result

## Basis-Boni der beteiligten Träger über ALLE Aktivierungen (Vorschau/Tests);
## jede Extra-Aktivierung zählt die Augen erneut. Rechnet mit dem LIEGENDEN
## Wert - den Wertwandel zwischen den Aktivierungen (Knochen/Glas) kennt nur
## DiceScoring._base_and_mult.
static func base_bonus(values: Array[int], materials: Array[String], participating: Array[int], charm_ids: Array[String], echo_slot: int = -1, levels: Dictionary = {}) -> float:
	var bonus := 0.0
	for i in participating:
		var info := level_of(levels, i)
		var activations := total_trigger_count(i, charm_ids, values[i], echo_slot, [], false, 0,
			_quartz_at(materials, i, level_in(info), charm_ids), participating.size())
		bonus += base_bonus_once(i, materials, charm_ids, level_in(info), values[i]) * activations
		if activations > 1:
			bonus += values[i] * (activations - 1)
	return bonus

## Mult-Boni der beteiligten Träger über ALLE Aktivierungen (Vorschau/Tests).
## Nur ADDITIV und nur auf dem LIEGENDEN Wert - der Glas-Krit und der Wertwandel
## zwischen den Aktivierungen lassen sich als Summe nicht ausdrücken; maßgeblich ist
## DiceScoring._base_and_mult.
static func mult_bonus(values: Array[int], materials: Array[String], participating: Array[int], charm_ids: Array[String] = [], echo_slot: int = -1, levels: Dictionary = {}) -> int:
	var bonus := 0
	for i in participating:
		var info := level_of(levels, i)
		var level := level_in(info)
		var effect_count := total_trigger_count(i, charm_ids, values[i], echo_slot, [], false, 0,
			_quartz_at(materials, i, level_in(info), charm_ids), participating.size())
		bonus += mult_bonus_once(i, values, materials, charm_ids, level) * effect_count
	return bonus

static func _quartz_at(materials: Array[String], i: int, level: int, charm_ids: Array[String]) -> int:
	return quartz_activations(materials[i] if i < materials.size() else "", level, charm_ids)

## Nehmen-Effekte: mutiert die faces der Pool-Würfel direkt (dauerhaft).
## Gold zahlt seinen Satz (Goldschmied legt drauf); Knochen wächst
## (Knochenleim: +3 Aufschlag, Knochenmark lässt jede Knochen-Auslösung ein Mal
## mehr feuern); Glas schrumpft, nie unter das Floor
## (Glasbläserpfeife hebt es auf 6); Essenz-Geld (Neon, Natriumdampf) und
## Helium-Wachstum reiten in derselben Schleife. Alles je Effekt-Aktivierung.
## essences/order: Slot -> Essenz-id und die kanonische Zählreihenfolge - beide
## Achsen MÜSSEN dieselben sein wie in der Wertung (Argon & Co.). Gelaufen wird
## in genau dieser REIHENFOLGE (_take_order), weil die Ansteckung (Miasma) quer
## über die Würfel wirkt: wer später zählt, findet den Zuwachs schon vor.
## lying: ALLE Slots mit einem Würfel auf dem Tisch - nur so kann ein ungewerteter Würfel
## die ungewerteten Übriggebliebenen sehen. Die Stufe liest diese Seite direkt aus
## den Defs, nicht aus dem ctx.
## block_hands/block_bare_dice: Stand dieses Blocks in der Etappe VOR dieser Hand (Mitternachtssonne,
## Neonmarker). discard_defs: die Ablage - nur das Radioteleskop greift hinein.
## participating sind die GEWERTETEN Slots (Vollzähler/Krypton weiten sie);
## combination ist die engere Menge der Kombinationswürfel - leer heißt "beide
## gleich", was ohne diese beiden Erweiterungen immer stimmt.
## chip_parts: die Steckplätze der genommenen Kombination (Relais, Endstufe).
## rig: das "rig" der Schrittliste in denselben Slots ({passed, extra}; {} ohne Expansions). combo_key: die genommene Kombination.
static func apply_take_effects(defs: Array[DieDefinition], face_indices: Array[int], materials: Array[String], participating: Array[int], charm_ids: Array[String] = [], echo_slot: int = -1, essences: Dictionary = {}, order: Array[int] = [], at_boss: bool = false, lying: Array[int] = [], block_hands: int = 0, block_bare_dice: int = 0, discard_defs: Array[DieDefinition] = [], combination: Array[int] = [], clause_growth: int = 0, chip_parts: Array = [], rig: Dictionary = {}, paths: Dictionary = {}, combo_key: String = "") -> TakeReport:
	var combo_slots := participating if combination.is_empty() else combination
	var ends := ComboPartEffects.combo_ends(_take_order(order, participating), combo_slots)
	# Die GEZEIGTEN Werte und der Schluss der Reihe: beide Achsen müssen exakt so
	# gezählt werden wie in der Wertung (Lichtsäule liest Gleichzahlen, das
	# Rücklicht das Schlusslicht), sonst driften Simulation und Def auseinander.
	var shown_values := _shown_values(defs, face_indices, charm_ids, essences)
	# Die Seiten-Achse liest den VERWANDELTEN Seitenwert - eingefroren vor jeder
	# Mutation, sonst zählte ein vom Miasma gewachsener Würfel andere Retrigger
	# als die Wertung.
	var charm_values := _charm_values(defs, face_indices, charm_ids)
	var tail_slot: int = int(order[order.size() - 1]) if not order.is_empty() else -1
	# Schwarzlicht zahlt je gewertetem Würfel ohne Material - einmal je Zug.
	var bare_dice := 0
	for k in participating:
		if k >= materials.size() or materials[k] == "":
			bare_dice += 1
	var report := TakeReport.new()
	report.bare_dice = bare_dice
	# Zündungs-Geld (Goldseiten, Essenz-Geld) zahlt die Zeremonie im Moment JEDER
	# Zündung - hier steht es nur noch als Summe, damit nichts doppelt bucht.
	report.activation_money = activation_money_total(plan_activation_money(defs, face_indices,
		materials, participating, charm_ids, echo_slot, essences, order, at_boss, block_hands, combination, chip_parts, rig,
		clause_growth, paths, combo_key))
	# Vor der ersten Mutation, wie im ctx der Wertung.
	var equal_faces := equal_face_info(defs, face_indices)
	var passed: Dictionary = rig.get("passed", {})
	var rig_extra: Dictionary = rig.get("extra", {})
	for i in _take_order(order, participating):
		if i >= defs.size() or i >= face_indices.size():
			continue
		var face: int = face_indices[i]
		if face < 0:
			continue
		var face_material: String = materials[i] if i < materials.size() else ""
		var essence_ids := EssenceEffects.set_at(essences, i)
		var level := EssenceEffects.boosted_level(face_level(defs[i], face), essence_ids)
		# Retrigger prüft den VERWANDELTEN Wert - wie in der Wertung.
		var shown: int = charm_values[i] if i < charm_values.size() else 0
		# Die beiden Achsen, exakt wie DiceScoring sie zählt.
		var die_triggers := die_trigger_count(i, charm_ids, echo_slot, essence_ids, at_boss,
			EssenceEffects.extra_activations(i, order, essences, charm_ids, shown_values, block_hands, paths)
				+ CharmEffects.extra_die_triggers(equal_faces.get(i, DiceScoring.NO_EQUAL_FACES), charm_ids, paths, combo_key, combo_slots.has(i)),
			participating.size(), tail_slot, combo_slots.has(i), chip_parts, ends.x, ends.y, paths)
		var face_triggers := face_trigger_count(shown, charm_ids, int(passed.get(i, 0))
			+ quartz_activations(face_material, level, charm_ids), essence_ids, paths, CharmEffects.sixes_before(i, order, charm_values))
		# Manometer: wie oft die ESSENZ dieses Würfels wirkt (Wachstum, Geld, Glieder).
		var essence_repeat := EssenceEffects.essence_repeat_count(i, order, essences, charm_ids)

		# Schwarzlicht zahlt je ZUG und hängt an keiner Zündung - es bleibt hier.
		report.money += EssenceEffects.bare_die_money_of(essence_ids, bare_dice, charm_ids,
			block_bare_dice + bare_dice)

		# Knochen/Glas/Helium laufen Zündung für Zündung: der prozentuale Satz
		# rechnet sich am schon veränderten Wert neu. Verschachtelt wie in der
		# Wertung - je Würfel-Trigger erst die Seiten-Zündungen, dann das
		# Röntgen-Glied.
		var before: int = defs[i].faces[face]
		var swelled := false
		var copper_once := copper_energy_once_for(face_material, level, charm_ids)
		var rig_more := int(rig_extra.get(i, 0))
		for t in die_triggers + (1 if rig_more > 0 else 0):
			for _f in (face_triggers if t < die_triggers else rig_more):
				if copper_once > 0:
					report.copper_energy += copper_once
					report.copper.append(i)
				defs[i].faces[face] = mutate_value_once(defs[i].faces[face], face_material, charm_ids, level, essence_ids, essence_repeat, clause_growth, paths)
				# Strahlungsdruck bläht die GANZE Schale: die obere Seite ist über
				# mutate_value_once schon gewachsen, die übrigen fünf folgen je
				# Zündung - jede auf IHREM Wert, der Druckkessel rechnet prozentual.
				swelled = _swell_other_faces(defs[i], face, essence_ids, charm_ids, essence_repeat) or swelled
				# Ansteckung an genau dieser Stelle - dieselbe wie in der Wertung.
				_infect_from(defs, face_indices, participating, i, face, essence_ids, charm_ids, report)
				# ...und direkt danach die Bestrahlung, in derselben Folge wie dort.
				_irradiate_from(defs, face_indices, participating, i, essence_ids, charm_ids, report, essence_repeat)
			# Röntgenlicht: die Gegenseite belichtet bei JEDEM Antritt, hinter dem
			# Zündungs-Batch dieses Triggers - genau wie in der Wertung.
			if t >= die_triggers:
				continue
			for link_face in EssenceEffects.essence_link_faces(defs[i], face, essence_ids):
				for _r in essence_repeat:
					_fire_link(defs[i], link_face, charm_ids, essence_ids, report, i, clause_growth)
		if defs[i].faces[face] > before:
			report.grown.append(i)
		elif defs[i].faces[face] < before:
			report.shrunk.append(i)
		elif swelled:
			report.grown.append(i)

		# Kontrastmittel: das Röntgenlicht belichtet die Achse durch - obere Seite
		# halbiert, Gegenseite verdreifacht, beides dauerhaft.
		_apply_contrast_agent(defs[i], face, essence_ids, charm_ids, report, i)

	if charm_ids.has(Charm.RECTIFIER):
		_rectify_faces(defs, face_indices, participating, essences, report)

	_spread_background_radiation(defs, participating, essences, charm_ids, lying, discard_defs, report)
	_keep_digits(defs, face_indices, participating, charm_ids, paths, report)
	return report

## Slot -> [obere Zahl, Zahl der Seiten, die sie tragen] (Gleichschliff), aus der Def gelesen.
static func equal_face_info(defs: Array[DieDefinition], face_indices: Array[int]) -> Dictionary:
	var out := {}
	for i in mini(defs.size(), face_indices.size()):
		var def := defs[i]
		if def != null and face_indices[i] >= 0 and face_indices[i] < def.faces.size() and def.faces[face_indices[i]] > 0:
			out[i] = [def.faces[face_indices[i]], def.faces.count(def.faces[face_indices[i]])]
	return out

## Verwandlungs-Charms am Meisterschritt: die neue Endziffer bleibt auf der liegenden Seite, nach allem anderen.
static func _keep_digits(defs: Array[DieDefinition], face_indices: Array[int], participating: Array[int],
		charm_ids: Array[String], paths: Dictionary, report: TakeReport) -> void:
	for i in participating:
		if i >= defs.size() or i >= face_indices.size() or defs[i] == null or face_indices[i] < 0:
			continue
		var before: int = defs[i].faces[face_indices[i]]
		var kept := CharmEffects.kept_value(before, charm_ids, paths)
		if kept == before:
			continue
		defs[i].faces[face_indices[i]] = kept
		var changed := report.grown if kept > before else report.shrunk
		if not changed.has(i):
			changed.append(i)

## Geld, das EINZELNE Zündungen erzeugen - Gold-Seiten und Essenz-Geld. Es zahlt
## im Moment seiner Zündung, nicht am Zugende, also braucht die Zeremonie es in
## genau der Verschachtelung, die auch apply_take_effects läuft (Würfel-Trigger ->
## Seiten-Zündungen -> Glieder dieses Triggers). Gold liest die Augen, mit denen die
## Zündung beginnt: die Werte laufen darum mit wie in apply_take_effects.
## Parameter wie apply_take_effects. Ergebnis je Slot:
##   {"groups": [{"firings": [int], "links": [int]}], "total": int}
## EINE Quelle: der Zug meldet die Summe als activation_money und bucht sie nicht.
static func plan_activation_money(defs: Array[DieDefinition], face_indices: Array[int], materials: Array[String], participating: Array[int], charm_ids: Array[String] = [], echo_slot: int = -1, essences: Dictionary = {}, order: Array[int] = [], at_boss: bool = false, block_hands: int = 0, combination: Array[int] = [], chip_parts: Array = [], rig: Dictionary = {}, clause_growth: int = 0, paths: Dictionary = {}, combo_key: String = "") -> Dictionary:
	# Vor der ersten Mutation, wie im ctx der Wertung.
	var equal_faces := equal_face_info(defs, face_indices)
	var passed: Dictionary = rig.get("passed", {})
	var rig_extra: Dictionary = rig.get("extra", {})
	var combo_slots := participating if combination.is_empty() else combination
	var ends := ComboPartEffects.combo_ends(_take_order(order, participating), combo_slots)
	# Der Goldschmied legt auf JEDEN Gold-Träger denselben Zuschlag - additiv über
	# jedem Satz, nie als Faktor auf ihn. Die Goldader kommt je Zündung dazu.
	var gold_surplus := GOLDSMITH_BONUS if charm_ids.has(Charm.GOLDSMITH) else 0
	var shown_values := _shown_values(defs, face_indices, charm_ids, essences)
	var charm_values := _charm_values(defs, face_indices, charm_ids)
	var tail_slot: int = int(order[order.size() - 1]) if not order.is_empty() else -1
	# Laufende obere Seiten der ganzen Hand: Ansteckung und Bestrahlung wirken quer.
	var running: Array[int] = []
	for k in defs.size():
		var top: int = face_indices[k] if k < face_indices.size() else -1
		running.append(defs[k].faces[top] if defs[k] != null and top >= 0 and top < defs[k].faces.size() else 0)
	var plan := {}
	# Die Goldader zählt die Gold-Zündungen der ganzen Nahme mit - deshalb läuft
	# der Plan in ZÄHLREIHENFOLGE, nicht slot-sortiert.
	var gold_so_far := 0
	for i in _take_order(order, participating):
		if i >= defs.size() or i >= face_indices.size():
			continue
		var face: int = face_indices[i]
		if face < 0:
			continue
		var face_material: String = materials[i] if i < materials.size() else ""
		var essence_ids := EssenceEffects.set_at(essences, i)
		var shown: int = charm_values[i]
		var level := EssenceEffects.boosted_level(face_level(defs[i], face), essence_ids)
		var die_triggers := die_trigger_count(i, charm_ids, echo_slot, essence_ids, at_boss,
			EssenceEffects.extra_activations(i, order, essences, charm_ids, shown_values, block_hands, paths)
				+ CharmEffects.extra_die_triggers(equal_faces.get(i, DiceScoring.NO_EQUAL_FACES), charm_ids, paths, combo_key, combo_slots.has(i)),
			participating.size(), tail_slot, combo_slots.has(i), chip_parts, ends.x, ends.y, paths)
		var face_triggers := face_trigger_count(shown, charm_ids, int(passed.get(i, 0))
			+ quartz_activations(face_material, level, charm_ids), essence_ids, paths, CharmEffects.sixes_before(i, order, charm_values))
		# Manometer: das ESSENZ-Geld zahlt mehrfach, das Gold der Seite nicht.
		var essence_repeat := EssenceEffects.essence_repeat_count(i, order, essences, charm_ids)
		# Das Essenz-Geld hängt am Wert der Seite bei Zugbeginn und wandert innerhalb des Zuges nicht.
		var soul_per_firing := EssenceEffects.money_of(essence_ids, defs[i].faces[face], participating.size()) * essence_repeat
		# Zyanidgas laugt die eigene Schale aus: je ZUG einmal, also an der ERSTEN
		# Zündung dieses Würfels. Das Scheidewasser greift dazu die Gold-Seiten der Mitwürfel an.
		var cyanide := EssenceEffects.gold_face_money_of(essence_ids, defs[i].materials, charm_ids,
			_foreign_gold_faces(defs, participating, i)) * essence_repeat
		var groups: Array[Dictionary] = []
		var total := 0
		var rig_more := int(rig_extra.get(i, 0))
		var link_values := {}
		for t in die_triggers + (1 if rig_more > 0 else 0):
			var firings: Array[int] = []
			for f in (face_triggers if t < die_triggers else rig_more):
				var vein := CharmEffects.gold_vein_rate(gold_so_far, charm_ids)
				var eyes := EssenceEffects.lens_value_of(essence_ids, CharmEffects.transform_value(running[i], charm_ids))
				var amount := gold_money_once_for(face_material, level, eyes, gold_surplus + vein, charm_ids) \
					+ soul_per_firing
				if t == 0 and f == 0:
					amount += cyanide
				if face_material == DieMaterial.GOLD:
					gold_so_far += 1
				firings.append(amount)
				total += amount
				running[i] = mutate_value_once(running[i], face_material, charm_ids, level, essence_ids,
					essence_repeat, clause_growth, paths)
				spread_miasma_once(running, i, participating, essence_ids, charm_ids)
				spread_radon_once(running, i, participating, essence_ids, charm_ids, essence_repeat)
			var links: Array[int] = []
			# Das Röntgen-Glied hängt an diesem Antritt, nicht am Zugende.
			for xray_face in (EssenceEffects.essence_link_faces(defs[i], face, essence_ids) if t < die_triggers else [] as Array[int]):
				for _r in essence_repeat:
					var lit := _link_money(defs[i], xray_face, charm_ids,
						gold_surplus + CharmEffects.gold_vein_rate(gold_so_far, charm_ids), link_values, essence_ids, clause_growth)
					if _face_is_gold(defs[i], xray_face):
						gold_so_far += 1
					links.append(lit)
					total += lit
			groups.append({"firings": firings, "links": links})
		plan[i] = {"groups": groups, "total": total}
	return plan

## Summe eines Zündungs-Plans - was der Zug NICHT mehr bucht.
static func activation_money_total(plan: Dictionary) -> int:
	var total := 0
	for slot in plan:
		total += int(plan[slot]["total"])
	return total

## Geld EINER Zündung einer Seite: nur Gold zahlt je Zündung, aus den Ziffern der Augen,
## der Härteofen zweimal. surplus = Goldschmied und Goldader. EINE Quelle für Plan und Zeremonie.
static func gold_money_once_for(face_material: String, level: int, eyes: int, surplus: int, charm_ids: Array[String]) -> int:
	if face_material != DieMaterial.GOLD:
		return 0
	return (gold_digits(eyes, level) + surplus) * payoff_repeats(level, charm_ids)

## Die Ziffern, die Gold je Stufe zahlt: Einer; Einer + Zehner; Quersumme.
static func gold_digits(eyes: int, level: int) -> int:
	if level >= 3:
		return digit_sum(eyes)
	if level == 2:
		return last_digit(eyes) + tens_digit(eyes)
	return last_digit(eyes)

## Energie EINER Zündung einer Seite: nur Kupfer speist, der Härteofen zweimal.
## EINE Quelle für obere Seite und Glied.
static func copper_energy_once_for(face_material: String, level: int, charm_ids: Array[String]) -> int:
	if face_material != DieMaterial.COPPER or level <= 0:
		return 0
	return int(COPPER_ENERGY[clampi(level, 1, COPPER_ENERGY.size()) - 1]) * payoff_repeats(level, charm_ids)

## Trägt diese Seite Gold? Die Goldader zählt ZÜNDUNGEN, also auch die der
## Glieder - und die kennen ihre Seite nur über die Def.
static func _face_is_gold(def: DieDefinition, face: int) -> bool:
	return def != null and face >= 0 and face < def.faces.size() \
		and def.materials[face] == DieMaterial.GOLD

## Gold EINER Glied-Zündung - das Glied trägt seine eigene Seite samt Stufe (nie die der
## oberen); running hält ihren laufenden Wert über die Antritte.
static func _link_money(def: DieDefinition, link_face: int, charm_ids: Array[String], surplus: int,
		running: Dictionary = {}, essence_ids: Array[String] = [], clause_growth: int = 0) -> int:
	if def == null or link_face < 0 or link_face >= def.faces.size():
		return 0
	var link_material: String = def.materials[link_face] if link_face < def.materials.size() else ""
	var link_level := EssenceEffects.boosted_level(face_level(def, link_face), essence_ids)
	var value: int = running.get(link_face, def.faces[link_face])
	running[link_face] = mutate_link_value_once(value, link_material, charm_ids, link_level, essence_ids,
		clause_growth)
	return gold_money_once_for(link_material, link_level, CharmEffects.transform_value(value, charm_ids),
		surplus, charm_ids)

## Die übrigen fünf Seiten unter Strahlungsdruck - jede wächst auf IHREM eigenen
## Wert (der Druckkessel rechnet prozentual). true, wenn wirklich etwas gewachsen ist.
static func _swell_other_faces(def: DieDefinition, up_face: int, essence_ids: Array[String], charm_ids: Array[String], essence_repeat: int = 1) -> bool:
	var swelled := false
	for other_face in def.faces.size():
		if other_face == up_face:
			continue
		for _r in maxi(1, essence_repeat):
			var growth := EssenceEffects.all_faces_growth_of(essence_ids, charm_ids, def.faces[other_face])
			if growth > 0:
				def.faces[other_face] += growth
				swelled = true
	return swelled

## Gold-Seiten aller ANDEREN gewerteten Würfel (Scheidewasser zählt sie).
static func _foreign_gold_faces(defs: Array[DieDefinition], participating: Array[int], slot: int) -> int:
	var count := 0
	for other in participating:
		if other == slot or other >= defs.size() or defs[other] == null:
			continue
		count += defs[other].materials.count(DieMaterial.GOLD)
	return count

## Kontrastmittel: beim Werten eines Röntgenlicht-Würfels halbiert sich seine
## obere Seite dauerhaft, seine Gegenseite verdreifacht sich. Einmal je Zug, nie
## je Auslösung; Stickstoff mindert nur die Halbierung.
static func _apply_contrast_agent(def: DieDefinition, face: int, essence_ids: Array[String],
		charm_ids: Array[String], report: TakeReport, slot: int) -> void:
	if def == null or not charm_ids.has(Charm.CONTRAST_AGENT) or not essence_ids.has(Essence.XRAY):
		return
	if face < 0 or face >= def.faces.size() or def.faces[face] / 2 <= 0:
		return
	var loss := shielded_loss(def.faces[face] / 2, essence_ids)
	if loss > 0:
		def.faces[face] -= loss
		if not report.shrunk.has(slot):
			report.shrunk.append(slot)
	var opposite := DieDefinition.opposite_face(face)
	if opposite >= 0 and opposite < def.faces.size():
		def.faces[opposite] *= 3
		if not report.grown.has(slot):
			report.grown.append(slot)

## Ansteckung EINER Zündung auf die Defs: die obere Seite des Miasma-Würfels gibt
## die abgerundete Hälfte ihrer Augen ab, und GENAU dieser Betrag wächst sofort
## auf jeder anderen gewerteten Seite der Hand - noch bevor sie zählt. Dieselbe
## Stelle und dieselbe Rechnung wie DiceScoring._base_and_mult, damit Simulation
## und Def nicht driften; die Empfänger meldet sie selbst als gewachsen, weil ihr
## eigener Vorher/Nachher-Vergleich längst gelaufen sein kann.
static func _infect_from(defs: Array[DieDefinition], face_indices: Array[int], participating: Array[int],
		slot: int, face: int, essence_ids: Array[String],
		charm_ids: Array[String], report: TakeReport) -> void:
	var amount := miasma_spread_once(defs[slot].faces[face], essence_ids)
	if amount <= 0:
		return
	defs[slot].faces[face] -= miasma_self_loss(amount, charm_ids, essence_ids)
	_grow_others(defs, face_indices, participating, slot, amount, report)

## Bestrahlung EINER Zündung auf die Defs: die oberen Seiten aller ANDEREN
## gewerteten Würfel wachsen dauerhaft. Gegenstück zu _infect_from und an
## derselben Stelle - nur gibt der Strahler nichts von sich her, und geschützt
## ist niemand (Schutz wehrt Verluste ab, kein Wachstum).
static func _irradiate_from(defs: Array[DieDefinition], face_indices: Array[int], participating: Array[int],
		slot: int, essence_ids: Array[String], charm_ids: Array[String], report: TakeReport,
		repeat: int = 1) -> void:
	var amount := EssenceEffects.radon_eye_gift(essence_ids, charm_ids) * maxi(1, repeat)
	if amount <= 0:
		return
	_grow_others(defs, face_indices, participating, slot, amount, report)

## Die oberen Seiten aller ANDEREN gewerteten Würfel wachsen um amount - Miasma
## und Bestrahlung teilen diesen Schritt; die Empfänger stehen in report.grown.
static func _grow_others(defs: Array[DieDefinition], face_indices: Array[int],
		participating: Array[int], slot: int, amount: int, report: TakeReport) -> void:
	for other in participating:
		if other == slot or other >= defs.size() or other >= face_indices.size() or defs[other] == null:
			continue
		var other_face: int = face_indices[other]
		if other_face < 0 or other_face >= defs[other].faces.size():
			continue
		defs[other].faces[other_face] += amount
		if not report.grown.has(other):
			report.grown.append(other)

## Hintergrundstrahlung: wird sie gewertet, wachsen ALLE Seiten ALLER liegenden
## Würfel dauerhaft - sie selbst eingeschlossen. Wachstum, also nie vom Stickstoff
## gemindert (der wehrt nur Verluste ab). Das Radioteleskop erreicht auch die
## Ablage; deren Würfel haben keinen Grubenslot, darum meldet sie eine Flagge.
static func _spread_background_radiation(defs: Array[DieDefinition], participating: Array[int],
		essences: Dictionary, charm_ids: Array[String], lying: Array[int],
		discard_defs: Array[DieDefinition], report: TakeReport) -> void:
	var growth := 0
	for i in participating:
		if EssenceEffects.grows_all_dice_of(EssenceEffects.set_at(essences, i)):
			growth += EssenceEffects.BACKGROUND_GROWTH
	if growth <= 0:
		return
	var touched: Array[int] = participating.duplicate()
	for i in lying:
		if not touched.has(i):
			touched.append(i)
	for slot in touched:
		if slot < 0 or slot >= defs.size() or defs[slot] == null:
			continue
		for face in defs[slot].faces.size():
			defs[slot].faces[face] += growth
		if not report.grown.has(slot):
			report.grown.append(slot)
	if not charm_ids.has(Charm.RADIO_TELESCOPE):
		return
	for die in discard_defs:
		# Ein Block spielt mehrmals: was liegt, ist oben schon gewachsen.
		if die == null or defs.has(die):
			continue
		for face in die.faces.size():
			die.faces[face] += growth
		report.discard_grown = true

## Gleichrichter: die oberen Seiten aller gewerteten Würfel gehen dauerhaft auf
## ihren aufgerundeten Mittelwert. LETZTER Wertwandel des Zuges - nach Knochen,
## Glas, Kontrastmittel und Miasma, damit er die Endwerte mittelt.
## Kein Schutz greift hier: der Gleichrichter gleicht an, er nimmt nichts weg.
static func _rectify_faces(defs: Array[DieDefinition], face_indices: Array[int], participating: Array[int], _essences: Dictionary, report: TakeReport) -> void:
	var sum := 0
	var count := 0
	for i in participating:
		if i >= defs.size() or i >= face_indices.size() or defs[i] == null:
			continue
		var face: int = face_indices[i]
		if face < 0 or face >= defs[i].faces.size():
			continue
		sum += defs[i].faces[face]
		count += 1
	if count == 0:
		return
	var mean := ceili(float(sum) / float(count))
	for i in participating:
		if i >= defs.size() or i >= face_indices.size() or defs[i] == null:
			continue
		var face: int = face_indices[i]
		if face < 0 or face >= defs[i].faces.size():
			continue
		var current: int = defs[i].faces[face]
		if mean == current:
			continue
		defs[i].faces[face] = mean
		if mean > current:
			if not report.grown.has(i):
				report.grown.append(i)
		elif not report.shrunk.has(i):
			report.shrunk.append(i)

## EINE Glied-Zündung auf die Def: Knochen/Glas wandeln die GLIED-Seite in IHRER
## Stufe (nie der der oberen). Ein Glied kann mehrfach zünden - dann wandert
## der Wert Zündung für Zündung weiter, wie der eingefrorene Wurf ihn gezählt
## hat. Das Gold des Glieds zahlt der Plan, nicht diese Buchung.
static func _fire_link(def: DieDefinition, link_face: int, charm_ids: Array[String], essence_ids: Array[String], report: TakeReport, slot: int, clause_growth: int = 0) -> void:
	if def == null or link_face < 0 or link_face >= def.faces.size():
		return
	var link_material: String = def.materials[link_face] if link_face < def.materials.size() else ""
	var link_level := EssenceEffects.boosted_level(face_level(def, link_face), essence_ids)
	# Ein Glied ist eine Zündung wie jede andere - auch sein Kupfer speist.
	var copper_once := copper_energy_once_for(link_material, link_level, charm_ids)
	if copper_once > 0:
		report.copper_energy += copper_once
		report.copper.append(slot)
	var before: int = def.faces[link_face]
	def.faces[link_face] = mutate_link_value_once(before, link_material, charm_ids, link_level, essence_ids,
		clause_growth)
	if def.faces[link_face] > before and not report.grown.has(slot):
		report.grown.append(slot)
	elif def.faces[link_face] < before and not report.shrunk.has(slot):
		report.shrunk.append(slot)

## Reihenfolge, in der die Nehmen-Effekte über die gewerteten Slots laufen: die
## Zählreihenfolge, denn die Ansteckung wirkt quer über die Würfel. Was die Reihe
## nicht nennt (ältere Aufrufer ohne order), hängt sich slot-sortiert hinten an.
static func _take_order(order: Array[int], participating: Array[int]) -> Array[int]:
	var walk: Array[int] = []
	for i in order:
		if participating.has(i) and not walk.has(i):
			walk.append(i)
	for i in participating:
		if not walk.has(i):
			walk.append(i)
	return walk

## Stufe des Materials DIESER Seite (Guard für Defs ohne volles levels-Array).
static func face_level(def: DieDefinition, face: int) -> int:
	return def.material_level(face) if def != null else 0

## Nur die Charm-Kette, ohne Essenz-Linse: die Seiten-Achse (Retrigger) liest
## genau diesen Wert, und er muss VOR jeder Mutation eingefroren sein.
static func _charm_values(defs: Array[DieDefinition], face_indices: Array[int], charm_ids: Array[String]) -> Array[int]:
	var out: Array[int] = []
	for k in defs.size():
		var face: int = face_indices[k] if k < face_indices.size() else -1
		if defs[k] == null or face < 0 or face >= defs[k].faces.size():
			out.append(0)
			continue
		out.append(CharmEffects.transform_value(defs[k].faces[face], charm_ids))
	return out

## Die GEZEIGTEN Werte aller Slots - dieselbe Linse wie DiceScoring.shown_value
## (Charm-Kette, dann die Essenz-Linse), nur ohne den Rückgriff auf
## DiceScoring: die Nehmen-Seite darf nicht auf die Wertung zeigen.
static func _shown_values(defs: Array[DieDefinition], face_indices: Array[int], charm_ids: Array[String], essences: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for k in defs.size():
		var face: int = face_indices[k] if k < face_indices.size() else -1
		if defs[k] == null or face < 0 or face >= defs[k].faces.size():
			out.append(0)
			continue
		out.append(EssenceEffects.lens_value_of(EssenceEffects.before_count(EssenceEffects.set_at(essences, k)),
			CharmEffects.transform_value(defs[k].faces[face], charm_ids)))
	return out

## Nackter Wachstumsschritt einer Knochen-Seite: +3, dann 10 % bzw. 20 % (aufgerundet).
static func _bone_step(value: int, level: int) -> int:
	if level >= 2:
		var percent := int(BONE_GROWTH_PERCENTS[clampi(level, 2, 3) - 2])
		return ceili(float(maxi(0, value)) * percent / 100.0)
	return BONE_GROWTH

## Schrumpfschritt einer Glas-Seite in jeder Stufe: 20 % (aufgerundet, mind. 1).
static func _glass_step(value: int) -> int:
	return maxi(1, ceili(float(value) * GLASS_SHRINK_PERCENT / 100.0))
