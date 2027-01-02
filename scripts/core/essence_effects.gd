class_name EssenceEffects
## Reine Wirkung der Essenzen (siehe Essence), über die id aufgelöst - nie ein
## stiller Zweig in scene_root oder DiceScoring. Eine Essenz gehört dem GANZEN
## Würfel und wirkt, sobald er wertet; sie ist Charakter, nie Seiten-Payload
## (das ist Material-Land): Auslösung, Reihenfolge, Physik, Ökonomie.
##
## AUSLÖSE-MATHE (Invariante): genau ZWEI Achsen, die sich multiplizieren -
## Würfel-Trigger (Essenz-Faktor, Echo-Kammer, Sauerstoff/Sonnenwind) × Seiten-
## Trigger (Quarz, Hasenpfote & Co.). INNERHALB einer Achse addiert alles.
## Mehr Achsen gibt es nicht, darum kann nichts explodieren.

## Radon strahlt auf jeden anderen Würfel der Kombination; die Bleischürze hebt
## den Satz. Die Quelle selbst verliert nichts.
const RADON_EYE_BONUS := 2
const RADON_EYE_BONUS_SHIELDED := 3

## Neon zahlt je gezähltem Würfel der HAND (sich selbst eingeschlossen, Krypton
## und Vollzähler mitgezählt), Natriumdampf je ANDEREM, Zyanidgas je eigener
## Gold-Seite - das Scheidewasser legt seinen kleineren Satz auf die Gold-Seiten
## der MITWÜRFEL.
const NEON_MONEY_PER_DIE := 2
const SODIUM_MONEY_PER_DIE := 3
const CYANIDE_PER_GOLD := 4
const AQUA_FORTIS_PER_GOLD := 1

## Grubengas: Basispunkte je Krit, der in dieser Hand VOR seiner Zündung fiel.
const FIREDAMP_BASE := 20

## Photonengas sammelt Licht: Augen je Auslösung, die vor ihm zählte.
const PHOTON_EYE_PER_TRIGGER := 5

## Strahlungsdruck bläht ALLE Seiten je Auslösung auf - der Druckkessel tauscht
## den festen Schritt gegen einen prozentualen (mindestens +1).
const PRESSURE_GROWTH := 2
const PRESSURE_GROWTH_PERCENT := 10

## Amalgam: zusätzliche ANTRITTE des Quecksilberdampf-Würfels selbst.
const AMALGAM_EXTRA := 2

## Xenon/Kugelblitz kriten fest; Elmsfeuer verdoppelt seinen Faktor im Sturm.
const XENON_CRIT := 1.5
const BALL_CRIT := 2.0
const STORM_FACTOR := 4

## Sonnensegel: Auslösungen je VERSCHIEDENER Essenz vor dem Sonnenwind (ohne den
## Charm zählt er jeden Essenz-Würfel einfach).
const SOLAR_SAIL_PER_ESSENCE := 2

## Acetylen brennt je Modul der Kombination; der Schneidbrenner legt Mult auf
## dieselbe Zahl. Ein leerer Chip gibt beide Male nichts.
const ACETYLENE_PER_PART := 10
const CUTTING_TORCH_PER_PART := 3

## Schwarzlicht zahlt je gewertetem Würfel ohne Material.
const BLACK_LIGHT_PER_DIE := 3

## Lichtsäule: zusätzliche Antritte, die JEDER andere gewertete Würfel gleicher
## ZIFFER bekommt (wie die Kombination: 16 und 26 gehören zusammen) - der Eisspiegel verdoppelt den Satz.
const LIGHT_PILLAR_ACTIVATIONS := 2
const LIGHT_PILLAR_ACTIVATIONS_MIRRORED := 4

## Mitternachtssonne: Antritte je schon genommener Hand dieser Etappe; der
## Polartag zählt jede doppelt.
const MIDNIGHT_SUN_ACTIVATIONS := 1
const MIDNIGHT_SUN_ACTIVATIONS_POLAR := 2

## Tscherenkow-Licht: je Aktivierung ein ×8-Krit, der 1 Energie VERBRENNT - ist
## keine mehr da, fällt er aus. Der Steuerstab macht ihn gratis und tauscht den
## festen Faktor gegen die gelagerte Energie.
const CHERENKOV_CRIT := 8.0

## Sternschnuppe und Gammablitz kriten nur in der ERSTEN genommenen Hand der Etappe;
## Meteorit und Magnetar lösen sie davon.
const SHOOTING_STAR_CRIT := 4.0
const GAMMA_BURST_CRIT := 10.0

## Vulkanblitz: Krit-Zuschlag je Fumble desselben Blocks in der Etappe.
const VOLCANIC_PER_FUMBLE := 2

## Fuchsfeuer: Augen je zwei Würfeln in der Ablage (Pilzgeflecht legt zusätzlich
## die Augensumme der Ablage drauf).
const FOXFIRE_PER_PAIR := 10

## Hintergrundstrahlung: dauerhaftes Wachstum JEDER Seite JEDES liegenden
## Würfels, je Wertung.
const BACKGROUND_GROWTH := 5

## Faktor der WÜRFEL-Achse - die einzige Stelle, an der auf ihr ein Faktor
## entsteht. Quecksilberdampf (Charm) legt +1 auf jeden Faktor, der überhaupt
## einer ist: das verbannte Material lebt als Verstärker weiter.
static func activation_factor(essence_id: String, charm_ids: Array[String] = [], at_boss: bool = false, paths: Dictionary = {}) -> int:
	var factor := 1
	match essence_id:
		Essence.ARGON:
			factor = 1 + ItemPath.amount(paths, ItemPath.essence(Essence.ARGON))
		Essence.MERCURY_VAPOR:
			factor = 3
		Essence.ST_ELMOS_FIRE:
			# Das Sturmglas hält den Sturm über der ganzen Etappe - nur für DIESEN
			# Würfel, nie global (Klauseln und Konditionen kippten sonst mit).
			factor = STORM_FACTOR if (at_boss or charm_ids.has(Charm.STORM_GLASS)) else 2
	if factor >= 2 and charm_ids.has(Charm.MERCURY_VAPOR):
		factor += 1
	return factor

## ADDITIVE Würfel-Trigger aus der Zählreihenfolge: Sauerstoff facht den NÄCHSTEN
## an, das Amalgam macht den Quecksilberdampf zur zweiten solchen Quelle, der
## Sonnenwind reitet auf jedem Essenz-Würfel, der vor ihm gezählt wurde (mit
## Sonnensegel: +2 je VERSCHIEDENER Essenz statt +1 je Würfel), und die Tarnkappe
## gibt jedem Krypton-Würfel einen Antritt dazu.
## Das Manometer facht den Würfel an, wenn er der EINZIGE beseelte der Hand ist;
## die Lichtsäule facht jeden anderen gewerteten Würfel gleicher Augenzahl an
## (dafür braucht sie values - die GEZEIGTEN Werte, auf denen auch die Reihe sortiert).
## order ist die kanonische Reihe (DiceScoring.trigger_order), nie eine physische.
## block_hands sind die schon genommenen Hände DIESES Blocks in der Etappe (Mitternachtssonne).
static func extra_activations(slot: int, order: Array[int], sets: Dictionary, charm_ids: Array[String] = [], values: Array[int] = [], block_hands: int = 0, paths: Dictionary = {}) -> int:
	var index := order.find(slot)
	if index < 0:
		return 0
	var extra := 0
	extra += _light_pillar_activations(slot, order, sets, charm_ids, values)
	extra += _midnight_sun_activations(slot, sets, charm_ids, block_hands)
	if index > 0:
		var before := set_at(sets, order[index - 1])
		if before.has(Essence.OXYGEN):
			extra += 1
	# Amalgam: der Quecksilberdampf-Würfel selbst tritt zweimal mehr an
	# (Würfel-Achse, additiv - der Faktor 3 der Essenz bleibt unberührt).
	if charm_ids.has(Charm.AMALGAM) and set_at(sets, slot).has(Essence.MERCURY_VAPOR):
		extra += AMALGAM_EXTRA
	# Tarnkappe oder Meisterschritt des Kryptons: der verborgene Würfel tritt einmal mehr an, beides stapelt nicht.
	if set_at(sets, slot).has(Essence.KRYPTON) \
			and (charm_ids.has(Charm.CAMOUFLAGE) or ItemPath.mastered(paths, ItemPath.essence(Essence.KRYPTON))):
		extra += 1
	# Echo-Kammer am Meisterschritt: auch der zweite der Reihe (den ersten zählt MaterialEffects.die_trigger_count).
	if index == 1 and ItemPath.mastered(paths, ItemPath.charm(Charm.ECHO_CHAMBER)):
		extra += CharmEffects.echo_retriggers(charm_ids, paths)
	if set_at(sets, slot).has(Essence.SOLAR_WIND):
		if charm_ids.has(Charm.SOLAR_SAIL):
			var seen: Array[String] = []
			for k in index:
				for essence_id in set_at(sets, order[k]):
					if not seen.has(essence_id):
						seen.append(essence_id)
			extra += SOLAR_SAIL_PER_ESSENCE * seen.size()
		else:
			for k in index:
				if not set_at(sets, order[k]).is_empty():
					extra += 1
	return extra

## Manometer: liegt GENAU EIN beseelter Würfel in der gewerteten Reihe, wirkt
## seine ESSENZ mehrfach - je Exemplar einmal mehr. Nicht der Würfel tritt öfter
## an (das wäre ein zweiter Faktor auf der Würfel-Achse), sondern die Essenz
## wirkt zweimal.
## Wiederholt wird: der Essenz-Krit (je Wiederholung ein EIGENER Schlag, nie im
## Quadrat), das Essenz-Geld je Zündung, das Seiten-Wachstum (Helium,
## Strahlungsdruck) und die Glieder (Röntgenlicht je Antritt).
## NICHT wiederholt: Linsen (Wasserstoff), die Augen-Umkehr der Antimaterie,
## Kryptons "zählt immer mit", der Schutz (Stickstoff), der Faktor der
## Würfel-Achse und alles, was einem Charm oder einem Material gehört.
static func essence_repeat_count(slot: int, order: Array[int], sets: Dictionary, charm_ids: Array[String] = []) -> int:
	var copies := charm_ids.count(Charm.PRESSURE_GAUGE)
	if copies == 0 or set_at(sets, slot).is_empty():
		return 1
	for other in order:
		if other != slot and not set_at(sets, other).is_empty():
			return 1
	return 1 + copies

## Lichtsäule: jeder ANDERE gewertete Würfel mit derselben Ziffer tritt öfter
## an - der Eisspiegel verdoppelt den Satz. Die Säule selbst geht leer aus.
static func _light_pillar_activations(slot: int, order: Array[int], sets: Dictionary, charm_ids: Array[String], values: Array[int]) -> int:
	if slot >= values.size():
		return 0
	var rate := LIGHT_PILLAR_ACTIVATIONS_MIRRORED if charm_ids.has(Charm.ICE_MIRROR) else LIGHT_PILLAR_ACTIVATIONS
	var extra := 0
	for other in order:
		if other == slot or other >= values.size() or values[other] % 10 != values[slot] % 10:
			continue
		if set_at(sets, other).has(Essence.LIGHT_PILLAR):
			extra += rate
	return extra

## Mitternachtssonne: sie geht nicht unter - je schon genommener Hand ihres
## Blocks in der Etappe tritt sie einmal mehr an, mit Polartag zweimal.
static func _midnight_sun_activations(slot: int, sets: Dictionary, charm_ids: Array[String], block_hands: int) -> int:
	if not set_at(sets, slot).has(Essence.MIDNIGHT_SUN):
		return 0
	var rate := MIDNIGHT_SUN_ACTIVATIONS_POLAR if charm_ids.has(Charm.POLAR_DAY) else MIDNIGHT_SUN_ACTIVATIONS
	return rate * maxi(0, block_hands)

## Fuchsfeuer: +10 Augen je ZWEI Würfeln in der Ablage, je Auslösung. Das
## Pilzgeflecht legt zusätzlich die Summe der oben liegenden Ablage-Seiten drauf.
static func discard_eye_bonus(essence_id: String, discard_values: Array[int], charm_ids: Array[String] = []) -> int:
	if essence_id != Essence.FOXFIRE:
		return 0
	var bonus := (discard_values.size() / 2) * FOXFIRE_PER_PAIR
	if charm_ids.has(Charm.MYCELIUM):
		for value in discard_values:
			bonus += value
	return bonus

static func discard_eye_bonus_of(essence_ids: Array[String], discard_values: Array[int], charm_ids: Array[String] = []) -> int:
	var total := 0
	for essence_id in essence_ids:
		total += discard_eye_bonus(essence_id, discard_values, charm_ids)
	return total

## Hintergrundstrahlung: wird sie gewertet, wachsen ALLE Seiten ALLER liegenden
## Würfel dauerhaft. Nehmen-Effekt wie das Miasma - die Wertung bleibt unberührt.
static func grows_all_dice(essence_id: String) -> bool:
	return essence_id == Essence.BACKGROUND_RADIATION

static func grows_all_dice_of(essence_ids: Array[String]) -> bool:
	for essence_id in essence_ids:
		if grows_all_dice(essence_id):
			return true
	return false

## Augen-Beitrag EINER Auslösung, nachdem die Charms ihren Augenwert gebildet
## haben. Antimaterie zählt NEGATIV - ihre Basis klemmt der Aufrufer. Der
## Wasserstoff sitzt NICHT hier: er ist eine Linse auf dem gezeigten WERT
## (lens_value), sonst verdoppelte er zweimal.
## Die Magnetfalle hält die Antimaterie im Feld: ihre Augen zählen wieder normal,
## der Krit bleibt.
static func eye_value(essence_id: String, eyes: int, charm_ids: Array[String] = []) -> int:
	match essence_id:
		Essence.ANTIMATTER:
			return eyes if charm_ids.has(Charm.MAGNETIC_TRAP) else -eyes
	return eyes

## Linse auf den GEZEIGTEN Wert, direkt nach der Charm-Verwandlungskette: der
## Wasserstoff verdoppelt. Der verdoppelte Wert ist der, den auch die Erkennung
## sieht (Überzahl-Regel: eine 6 zeigt 12 und bildet Kombinationen als 2).
static func lens_value(essence_id: String, value: int) -> int:
	match essence_id:
		Essence.HYDROGEN:
			return value * 2
	return value

## Additiver Mult EINER Auslösung: das Halogen leuchtet die Hand aus.
static func mult_bonus_once(essence_id: String, paths: Dictionary = {}) -> int:
	return ItemPath.amount(paths, ItemPath.essence(Essence.HALOGEN)) if essence_id == Essence.HALOGEN else 0

## Photonengas: +5 Augen je Auslösung, die in dieser Hand VOR dieser zählte.
static func trigger_eye_bonus(essence_id: String, triggers_before: int) -> int:
	if essence_id != Essence.PHOTON_GAS:
		return 0
	return PHOTON_EYE_PER_TRIGGER * maxi(0, triggers_before)

## Acetylen: Basispunkte je Modul der genommenen Kombination, je Auslösung. Der
## Schneidbrenner legt Mult auf dieselbe Zahl.
static func combo_part_base(essence_id: String, part_count: int) -> int:
	if essence_id != Essence.ACETYLENE:
		return 0
	return ACETYLENE_PER_PART * maxi(0, part_count)

static func combo_part_mult(essence_id: String, part_count: int, charm_ids: Array[String] = []) -> int:
	if essence_id != Essence.ACETYLENE or not charm_ids.has(Charm.CUTTING_TORCH):
		return 0
	return CUTTING_TORCH_PER_PART * maxi(0, part_count)

## Vorlauf der Hand-Zähler: normal fängt jede Hand bei null an, die Dunkelkammer
## (Auslösungen, Photonengas) und die Gewitterfront (Krits, Ozon) schleppen mit,
## was die bisherigen Hände DIESES Blocks in der Etappe angesammelt haben. Der Aufrufer legt den
## Wert als Startstand in seinen Zähler - dann bleiben beide Leser unverändert.
static func block_trigger_offset(charm_ids: Array[String], block_triggers: int) -> int:
	return maxi(0, block_triggers) if charm_ids.has(Charm.DARKROOM) else 0

static func block_crit_offset(charm_ids: Array[String], block_crits: int) -> int:
	return maxi(0, block_crits) if charm_ids.has(Charm.STORM_FRONT) else 0

## Radon strahlt: bei JEDER seiner Zündungen wachsen die oberen Seiten aller
## ANDEREN gewerteten Würfel DAUERHAFT um +2 Augen - unter der Bleischürze um +3.
## Die Augen wandern also wirklich (Miasma-Grammatik ins Positive); ein Gewinn
## wird nie geblockt, Stickstoff wehrt nur Verluste ab.
static func radon_eye_gift(essence_ids: Array[String], charm_ids: Array[String] = []) -> int:
	if not essence_ids.has(Essence.RADON):
		return 0
	return RADON_EYE_BONUS_SHIELDED if charm_ids.has(Charm.LEAD_APRON) else RADON_EYE_BONUS

## Wie viel der Blitzableiter auf den Kugelblitz-Krit legt: 1 je gewertetem
## Kugelblitz-Würfel (ohne den Charm nichts). Einmal je Hand bestimmt, wie der
## Grubengas-Schritt - der Krit darf sich nicht mitten in der Hand ändern.
static func ball_crit_bonus(scored: Array[int], sets: Dictionary, charm_ids: Array[String]) -> int:
	if not charm_ids.has(Charm.LIGHTNING_ROD):
		return 0
	var count := 0
	for slot in scored:
		if set_at(sets, slot).has(Essence.BALL_LIGHTNING):
			count += 1
	return count

## Essenz-Krit EINER Auslösung (Material-Krit-Substufe, VOR den Charm-Krits).
## crits_before: Krits, die in dieser Hand schon zündeten (Ozon).
## ball_bonus: Zuschlag des Blitzableiters auf den Kugelblitz.
## wild_value: die Zahl, zu der sich das Polarlicht macht - nur der Polarfilter
## setzt sie, sonst 0 (= kein Krit).
## energy: die noch VERFÜGBARE Energie (Tscherenkow verbrennt je Schlag eine,
## der Aufrufer zählt herunter - siehe spends_energy).
## first_hand: GameRun.first_hand (Sternschnuppe, Gammablitz).
## volcanic: was der Vulkanblitz auf ×1 legt (DiceScoring.volcanic_bonus_in).
## first_firing: die ERSTE Zündung dieser Nahme (Würfel-Trigger 0, Seiten-Zündung
## 0) - nur die Sternschnuppe fragt danach, ihr Strich fällt genau einmal.
static func crit_once_for(essence_id: String, value: int, crits_before: int = 0,
		ball_bonus: int = 0, wild_value: int = 0, charm_ids: Array[String] = [],
		energy: int = 0, first_hand: bool = false, volcanic: int = 0,
		first_firing: bool = true) -> float:
	match essence_id:
		Essence.XENON:
			return XENON_CRIT
		Essence.BALL_LIGHTNING:
			return BALL_CRIT + float(maxi(0, ball_bonus))
		Essence.OZONE:
			return maxf(1.0, 1.0 + float(crits_before))
		Essence.ANTIMATTER:
			return maxf(1.0, float(value))
		Essence.AURORA:
			return maxf(1.0, float(wild_value))
		Essence.CHERENKOV:
			# Mit Steuerstab kostet der Schlag nichts und schlägt ×(gelagerte Energie).
			if charm_ids.has(Charm.MODERATOR):
				return maxf(1.0, float(maxi(0, energy)))
			return CHERENKOV_CRIT if energy > 0 else 1.0
		Essence.SHOOTING_STAR:
			# Ein Strich am Himmel: der Würfel löst normal aus, der Krit fällt aber
			# genau EINMAL - beim ersten Zünden der ersten Hand. Der
			# Meteorit lässt ihn in JEDER Hand eintreten, nie öfter als einmal.
			if not first_firing:
				return 1.0
			return SHOOTING_STAR_CRIT if (first_hand or charm_ids.has(Charm.METEORITE)) else 1.0
		Essence.GAMMA_BURST:
			return GAMMA_BURST_CRIT if (first_hand or charm_ids.has(Charm.MAGNETAR)) else 1.0
		Essence.VOLCANIC_LIGHTNING:
			return maxf(1.0, 1.0 + float(maxi(0, volcanic)))
	return 1.0

## Zahlt DIESER Schlag Energie? Nur der Tscherenkow, und nur ohne Steuerstab.
## Der Aufrufer führt den laufenden Rest und zieht je Schlag eine ab.
static func spends_energy(essence_ids: Array[String], charm_ids: Array[String]) -> bool:
	return essence_ids.has(Essence.CHERENKOV) and not charm_ids.has(Charm.MODERATOR)

## Geld EINER Auslösung: Neon je gezähltem Würfel, Natriumdampf je Mitwürfel.
## scored_size ist die GANZE gewertete Hand (Krypton und Vollzähler zählen mit),
## nie die engere Kombination. Gebucht wird über GameRun.add_money. (Zyanidgas
## zahlt je ZUG statt je Auslösung - siehe gold_face_money_of; es reitet auf der
## ERSTEN Zündung.)
static func money_for(essence_id: String, _value: int, scored_size: int) -> int:
	match essence_id:
		Essence.NEON:
			return maxi(0, scored_size) * NEON_MONEY_PER_DIE
		Essence.SODIUM_VAPOR:
			return maxi(0, scored_size - 1) * SODIUM_MONEY_PER_DIE
	return 0

## Grubengas: +20 Basispunkte je Krit, der in dieser Hand VOR dieser Zündung
## zündete. Der Zuschlag fällt an SEINER Auslösung, nicht am fremden Krit - er
## hängt also an der Reihenfolge, und das ist die Absicht.
static func firedamp_base(essence_id: String, crits_before: int) -> int:
	if essence_id != Essence.FIREDAMP:
		return 0
	return FIREDAMP_BASE * maxi(0, crits_before)

static func firedamp_base_of(essence_ids: Array[String], crits_before: int) -> int:
	var total := 0
	for essence_id in essence_ids:
		total += firedamp_base(essence_id, crits_before)
	return total

## Wachstum EINER Seite je Auslösung: Helium hebt die obere, Strahlungsdruck
## bläht den ganzen Würfel. value ist der Wert DIESER Seite - der Druckkessel
## rechnet prozentual, also braucht das Wachstum die Zahl, auf die es fällt.
static func face_growth(essence_id: String, charm_ids: Array[String] = [], value: int = 0, paths: Dictionary = {}) -> int:
	match essence_id:
		Essence.HELIUM:
			return ItemPath.amount(paths, ItemPath.essence(Essence.HELIUM))
		Essence.RADIATION_PRESSURE:
			if charm_ids.has(Charm.PRESSURE_VESSEL):
				return maxi(1, ceili(float(maxi(0, value)) * PRESSURE_GROWTH_PERCENT / 100.0))
			return PRESSURE_GROWTH
	return 0

## Wachstum, das ALLE Seiten trifft (Strahlungsdruck) - die obere folgt schon
## über face_growth, die übrigen schreibt der Zug.
static func all_faces_growth(essence_id: String, charm_ids: Array[String] = [], value: int = 0) -> int:
	if essence_id == Essence.RADIATION_PRESSURE:
		return face_growth(essence_id, charm_ids, value)
	return 0

## Firnis: seine Materialseiten zählen in Wertung UND Nehmen eine Stufe höher; die
## Stufe in der Def bleibt.
static func level_boost(essence_id: String) -> int:
	return 1 if essence_id == Essence.VARNISH else 0

## Stufe, mit der gezählt wird. Eine nackte Seite bleibt nackt, Stufe 3 bleibt 3.
static func boosted_level(level: int, essence_ids: Array[String]) -> int:
	var boost := level_boost_of(essence_ids)
	if level <= 0 or boost <= 0:
		return level
	return mini(DieMaterial.MAX_LEVEL, level + boost)

## Krypton zählt IMMER mit: er tritt an, auch wenn er nicht zur Kombination
## gehört (Augen, Material, würfelgebundene Charms). Die ERKENNUNG bleibt davon
## unberührt - participating und die Kombi-Charms sehen ihn nicht, genau wie beim
## Vollzähler.
static func always_scored(essence_ids: Array[String]) -> bool:
	return essence_ids.has(Essence.KRYPTON)

static func always_scored_of(sets: Dictionary, slot: int) -> bool:
	return always_scored(before_count(set_at(sets, slot)))

## Die Seiten, die das RÖNTGENLICHT mitwertet: die Gegenseite, einmal je
## WÜRFEL-Trigger (ein Argon-Röntgen-Würfel belichtet also zweimal). Keine
## Chance, keine Kette; das Glied hängt hinter dem
## Zündungs-Batch seines Antritts.
static func essence_link_faces(die: DieDefinition, up_face: int, essence_ids: Array[String]) -> Array[int]:
	var faces: Array[int] = []
	if die == null or up_face < 0 or up_face >= 6:
		return faces
	if essence_ids.has(Essence.XRAY):
		faces.append(DieDefinition.opposite_face(up_face))
	return faces

## Die Glied-Seiten, die der ctx mitträgt: auch die der Quintessenz, die sich das
## Röntgenlicht erst beim Zählen borgt (DiceScoring.counted_ctx siebt).
static func carried_link_faces(die: DieDefinition, up_face: int) -> Array[int]:
	if die == null or not [Essence.XRAY, Essence.QUINTESSENCE].has(die.essence_id):
		return []
	return essence_link_faces(die, up_face, [Essence.XRAY] as Array[String])

## Polarlicht: seine Augenzahl gilt der KOMBINATIONSSUCHE als Joker. Die Augen
## selbst bleiben die aufgedruckten - der Joker verschiebt nur, WELCHE Kategorie
## zutrifft, nie wie viel sie zahlt.
static func is_wild(essence_id: String) -> bool:
	return essence_id == Essence.AURORA

## Löschgas: dieser Würfel schluckt einen Fumble, an dem er beteiligt war, einmal je Hand.
static func smothers_farkle(essence_id: String) -> bool:
	return essence_id == Essence.CARBON_DIOXIDE

## Narbe: ein echter Fumble mit ihm lässt ALLE seine Seiten dauerhaft wachsen.
const SCAR_GROWTH := 3

static func scars_on_fumble(essence_id: String) -> bool:
	return essence_id == Essence.SCAR

## Miasma: NACH jeder Zündung halbiert sich seine obere Seite dauerhaft, und genau
## dieser Betrag wächst auf jeder anderen gewerteten Seite der Hand - verschachtelt
## in die Zählung, spätere Würfel zählen also schon den Zuwachs.
static func redistributes_faces(essence_id: String) -> bool:
	return essence_id == Essence.MIASMA

static func redistributes_faces_of(essence_ids: Array[String]) -> bool:
	for essence_id in essence_ids:
		if redistributes_faces(essence_id):
			return true
	return false

## Zyanidgas: +$2 je Gold-Seite DIESES Würfels, einmal je Zug. Das Scheidewasser
## legt zusätzlich $1 je Gold-Seite der MITWÜRFEL drauf (foreign_gold_faces zählt
## sie - der Aufrufer kennt die Defs, die Essenz nicht).
## Gezahlt wird an der ERSTEN Zündung des Würfels (MaterialEffects.
## plan_activation_money), damit das Geld sichtbar aus ihm herauskommt.
static func gold_face_money_of(essence_ids: Array[String], materials: Array[String],
		charm_ids: Array[String] = [], foreign_gold_faces: int = 0) -> int:
	if not essence_ids.has(Essence.CYANIDE):
		return 0
	var money := materials.count(DieMaterial.GOLD) * CYANIDE_PER_GOLD
	if charm_ids.has(Charm.AQUA_FORTIS):
		money += maxi(0, foreign_gold_faces) * AQUA_FORTIS_PER_GOLD
	return money

## Schwarzlicht: +$3 je gewertetem Würfel, der kein Material zeigt - einmal je
## ZUG wie das Zyanidgas, nie je Auslösung. bare_dice zählt der Aufrufer, er
## kennt die Materialien der Hand.
## Der Neonmarker eskaliert: zusätzlich $1 je materiallosem Würfel, den dieser
## Block in der Etappe schon gewertet hat - block_bare_dice ist dieser Stand INKLUSIVE dieser Hand.
static func bare_die_money_of(essence_ids: Array[String], bare_dice: int,
		charm_ids: Array[String] = [], block_bare_dice: int = 0) -> int:
	if not essence_ids.has(Essence.BLACK_LIGHT):
		return 0
	var money := maxi(0, bare_dice) * BLACK_LIGHT_PER_DIE
	if charm_ids.has(Charm.HIGHLIGHTER):
		money += maxi(0, block_bare_dice)
	return money

# --- Quintessenz: EINE Aggregation, nie verstreute Sonderfälle ------------------

## Nicht borgbar ist die Essenz mit EIGENEM Speicher am Würfel-Exemplar (die
## Phosphoreszenz hängt an ihrem Basis-Speicher) - ein geborgter Speicher gehörte
## sonst zwei Würfeln. Dazu die Joker-Eigenschaft des Polarlichts: zwei Joker, und
## die Erkennung verlöre ihre Unikat-Annahme.
const UNCOPYABLE := [Essence.AURORA, Essence.PHOSPHORESCENCE]

## Wirksame Essenz-Mengen beim ZÄHLEN: normal die eigene, für die Quintessenz dazu die
## der Würfel direkt links und rechts in der Zählreihe order, mit dem Alkahest
## (whole_hand) die der ganzen Reihe. Einzige Stelle, an der kopiert wird. Was VOR dem
## Zählen gilt (Erkennung, Reihe, Fumble), liest nur die eigene Essenz (before_count).
static func effective_sets(essences: Dictionary, order: Array[int], whole_hand: bool = false) -> Dictionary:
	var sets := {}
	for slot in essences:
		var own := set_at(essences, slot)
		if not own.is_empty():
			sets[slot] = own
	for k in order.size():
		if essence_at(essences, order[k]) != Essence.QUINTESSENCE:
			continue
		var effective: Array[String] = [Essence.QUINTESSENCE]
		for other in order.size():
			if other != k and (whole_hand or absi(other - k) == 1):
				_borrow_into(effective, essence_at(essences, order[other]))
		sets[order[k]] = effective
	return sets

## Die Essenzen, die schon VOR dem Zählen gelten: geborgt wird erst in der Reihe.
static func before_count(essence_ids: Array[String]) -> Array[String]:
	if essence_ids.has(Essence.QUINTESSENCE):
		return [Essence.QUINTESSENCE]
	return essence_ids

static func borrows_whole_hand(charm_ids: Array[String]) -> bool:
	return charm_ids.has(Charm.ALKAHEST)

## Nimmt eine fremde Essenz in die Menge auf - leere, unkopierbare und schon
## enthaltene fallen durch.
static func _borrow_into(effective: Array[String], borrowed: String) -> void:
	if borrowed != "" and not UNCOPYABLE.has(borrowed) and not effective.has(borrowed):
		effective.append(borrowed)

## Wirksame Menge eines Slots ([] = essenzlos). Liest BEIDE Formen: Slot -> id
## und Slot -> Menge (die eigene Essenz vorn, dahinter die geborgten).
static func set_at(sets: Dictionary, slot: int) -> Array[String]:
	var out: Array[String] = []
	var value: Variant = sets.get(slot, [])
	if typeof(value) == TYPE_STRING:
		var single := str(value)
		if single != "":
			out.append(single)
		return out
	out.assign(value)
	return out

## Der EINZIGE Faktor der Würfel-Achse: bei geborgten Essenzen das MAXIMUM, nie
## das Produkt - genau ein Faktor je Achse ist der ganze Grund, warum Quecksilber
## als Seiten-Material gehen musste.
static func activation_factor_of(essence_ids: Array[String], charm_ids: Array[String] = [], at_boss: bool = false, paths: Dictionary = {}) -> int:
	var best := 1
	for essence_id in essence_ids:
		best = maxi(best, activation_factor(essence_id, charm_ids, at_boss, paths))
	return best

## Augen-Beitrag durch ALLE wirksamen Essenzen nacheinander (Antimaterie kehrt um -
## Verkettung ist gewollt).
static func eye_value_of(essence_ids: Array[String], eyes: int, charm_ids: Array[String] = []) -> int:
	var result := eyes
	for essence_id in essence_ids:
		result = eye_value(essence_id, result, charm_ids)
	return result

## Linse ALLER wirksamen Essenzen auf den gezeigten Wert (Wasserstoff verdoppelt).
static func lens_value_of(essence_ids: Array[String], value: int) -> int:
	var result := value
	for essence_id in essence_ids:
		result = lens_value(essence_id, result)
	return result

static func mult_bonus_of(essence_ids: Array[String], paths: Dictionary = {}) -> int:
	var total := 0
	for essence_id in essence_ids:
		total += mult_bonus_once(essence_id, paths)
	return total

static func trigger_eye_bonus_of(essence_ids: Array[String], triggers_before: int) -> int:
	var total := 0
	for essence_id in essence_ids:
		total += trigger_eye_bonus(essence_id, triggers_before)
	return total

static func combo_part_base_of(essence_ids: Array[String], part_count: int) -> int:
	var total := 0
	for essence_id in essence_ids:
		total += combo_part_base(essence_id, part_count)
	return total

static func combo_part_mult_of(essence_ids: Array[String], part_count: int, charm_ids: Array[String] = []) -> int:
	var total := 0
	for essence_id in essence_ids:
		total += combo_part_mult(essence_id, part_count, charm_ids)
	return total

## Stufen-Aufschlag der Wertung (Firnis) - das Maximum, nie die Summe.
static func level_boost_of(essence_ids: Array[String]) -> int:
	var best := 0
	for essence_id in essence_ids:
		best = maxi(best, level_boost(essence_id))
	return best

static func money_of(essence_ids: Array[String], value: int, scored_size: int) -> int:
	var total := 0
	for essence_id in essence_ids:
		total += money_for(essence_id, value, scored_size)
	return total

static func face_growth_of(essence_ids: Array[String], charm_ids: Array[String] = [], value: int = 0, paths: Dictionary = {}) -> int:
	var total := 0
	for essence_id in essence_ids:
		total += face_growth(essence_id, charm_ids, value, paths)
	return total

static func all_faces_growth_of(essence_ids: Array[String], charm_ids: Array[String] = [], value: int = 0) -> int:
	var total := 0
	for essence_id in essence_ids:
		total += all_faces_growth(essence_id, charm_ids, value)
	return total

## Krits ALLER wirksamen Essenzen multipliziert - hier ist das Produkt richtig, es
## sind verschiedene Schläge (geborgtes Xenon + Kugelblitz ergibt ×3).
static func crit_of(essence_ids: Array[String], value: int, crits_before: int = 0,
		ball_bonus: int = 0, wild_value: int = 0, charm_ids: Array[String] = [],
		energy: int = 0, first_hand: bool = false, volcanic: int = 0,
		first_firing: bool = true) -> float:
	var factor := 1.0
	for essence_id in essence_ids:
		factor *= crit_once_for(essence_id, value, crits_before, ball_bonus, wild_value,
			charm_ids, energy, first_hand, volcanic, first_firing)
	return maxf(1.0, factor)

## Essenz-id eines Slots aus dem ctx-Dictionary ("" = keine).
## Die EIGENE Essenz eines Slots ("" = keine) - Identität, nicht Wirkung. Für
## das, was an einem Würfel WIRKT, gibt es set_at (die Quintessenz borgt sich
## fremde Essenzen). Liest beide ctx-Formen.
static func essence_at(essences: Dictionary, slot: int) -> String:
	var found := set_at(essences, slot)
	return found[0] if not found.is_empty() else ""
