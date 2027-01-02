class_name ScoreBreakdown
## Zerlegt die Wertung einer Hand in eine geordnete Schrittliste für die
## Zähl-Animation. Die Schritte spiegeln exakt die Formel und TRIGGER-
## REIHENFOLGE von DiceScoring.score_category: Würfel in Reihen-Ordnung
## (trigger_order), je Zündung Augen -> Material -> würfelgebundene
## Charms (additiv, dann Krits); danach statische Charms strikt in Besitz-
## Reihenfolge, zuletzt das Verschmelzen. Jeder Schritt trägt Zwischenstände,
## damit die Anzeige nie von der Rechnung abweicht.

## Ab hier wissenschaftlich („1.23e45“); darunter die ganze Zahl wie bisher.
const POINTS_SCIENTIFIC_FROM := 1.0e11

## DIE Anzeige einer Punktzahl: ganz bis < 1e11, dann „1.23e45“, INF als „inf“, nie „nan“.
static func format_points(v: float) -> String:
	if is_nan(v):
		return "0"
	if is_inf(v):
		return "-inf" if v < 0.0 else "inf"
	var a := absf(v)
	if a < POINTS_SCIENTIFIC_FROM:
		return "%d" % int(roundf(v))
	var power := floori(log(a) / log(10.0))
	var lead := a / pow(10.0, power)
	# Rundungsgrenzen: 9.995 wird 1.00 der nächsten Potenz.
	if lead >= 10.0 or snappedf(lead, 0.01) >= 10.0:
		power += 1
		lead = a / pow(10.0, power)
	elif lead < 1.0:
		power -= 1
		lead = a / pow(10.0, power)
	return "%s%.2fe%d" % ["-" if v < 0.0 else "", lead, power]

## Baut die Schrittliste - Parameter wie DiceScoring.score_category.
## Ergebnis: key, light, participating, eye_slots, combo, combo_falls, combo_factor_steps, part_steps,
## die_steps, part_crit_steps, charm_steps, row_crit_steps, base,
## mult, merge_total, post_steps, total (== score_category).
## "light" ist die Lichtquelle, "combo_falls" je Tiefe, was ihr Licht trifft: {keys, base_add, mult_add, base_after,
## mult_after}; "combo" trägt deren Summe, PUR; jede Kopie des Dreifachen Bodens ist ein
## eigener "combo_factor_step" dahinter - sonst reiste ihr Faktor
## unsichtbar in der Kombinationszahl mit.
## Jedes Kombi-Modul ist danach ein eigener "part_steps"-Eintrag (in
## Fallfolge, mit row und slot), jedes Krit-Modul ein eigener "part_crit_steps"-Eintrag; Würfel-Teile
## reisen im Charm-Anteil ihrer Zündung mit und nennen ihre "part_slots" (Platten-Indizes).
## Jeder Würfel-Schritt spielt seine "die_triggers" nacheinander (auch bei nur
## einem): je Gruppe erst die "firings" der Seiten-Achse, dann die "links" dieses
## Triggers (das Röntgen-Glied). Ein Puls ist Würfel-Puls -> Charm-Anteil
## -> Krit-Schläge, mit After-Ständen je Teilschritt; "crit_steps" listet JEDEN
## Krit einzeln (Material, Essenz, dann je Charm-Position), damit zwei Kopien auch
## zweimal einschlagen - "crit_x" bleibt ihr Produkt. Je Zündung trägt der
## Eintrag "value" (die gezählte Augenzahl) und "value_after" (der physische
## Wert danach) - daraus schaltet die Grubenanimation die Ziffer um.
static func build(key: String, dice: Array[int], charm_ids: Array[String] = [], is_first_hand: bool = false, materials: Array[String] = [], combo_parts: Dictionary = {}, ctx: Dictionary = {}) -> Dictionary:
	# Verwandlung zuerst - wie in DiceScoring; raw bleibt für die Charm-Zuordnung.
	var raw := dice
	dice = DiceScoring.shown_values(dice, charm_ids, ctx)
	# Derselbe Vorspann wie in DiceScoring._base_and_mult - eine Quelle, sonst
	# zeigt die Animation einen Würfel, den die Wertung übersprungen hat.
	var shape := DiceScoring.hand_shape(key, raw, charm_ids, ctx)
	# Das Sicherheitsnetz am Ende braucht den ungezählten ctx: counted_ctx gilt nur einmal je Hand.
	var given_ctx := ctx
	ctx = DiceScoring.counted_ctx(ctx, shape["order"], charm_ids)
	var paths := DiceScoring.paths_in(ctx)
	var participating: Array[int] = shape["participating"]
	var scored: Array[int] = shape["scored"]
	var essences := DiceScoring.essences_in(ctx)
	# Reihen-Ordnung = die aufgereihte Reihe (wertungsrelevant, siehe trigger_order).
	var eye_slots: Array[int] = shape["order"]
	# Expansions wie in DiceScoring: Shader-Wachstum, weitergegebenes Quarz, weitere Zündungen.
	var rig := DiceScoring.rig_hand(key, eye_slots, materials, ctx, charm_ids)
	var rig_growth: Dictionary = rig.get("growth", {})
	var rig_extra: Dictionary = rig.get("extra", {})
	var passed: Dictionary = rig.get("passed", {})
	var at_boss := bool(ctx.get(DiceScoring.CTX_AT_BOSS, false))
	# Parallelschaltungen ziehen ihre Energie zuerst - wie in DiceScoring.
	var circuit_energy := maxi(0, int(ctx.get(DiceScoring.CTX_ENERGY, 0)))
	var light := DiceScoring.light_start(ctx, key)
	var row := ComboRows.row_of(light)
	var lit := ComboPartEffects.lit_sockets(combo_parts, light, paths)
	var chip := ComboPartEffects.merged_chip(lit, circuit_energy)
	var circuit_spent := ComboPartEffects.circuit_cost(chip)
	var merged_slots := ComboPartEffects.merged_slots(lit)
	var has_die_bonus := not materials.is_empty() or not charm_ids.is_empty() \
		or not essences.is_empty() or not passed.is_empty() or ComboPartEffects.has_die_parts(chip)
	# Krits dieser Hand, laufend gezählt - wie in DiceScoring._base_and_mult
	# (Ozon wächst mit ihnen, das Grubengas legt sie auf seine eigene Zündung).
	# Beide Zähler
	# starten beim Etappenstand, wenn Gewitterfront bzw. Dunkelkammer stehen.
	var crit_offset := EssenceEffects.block_crit_offset(charm_ids, int(ctx.get(DiceScoring.CTX_BLOCK_CRITS, 0)))
	var trigger_offset := EssenceEffects.block_trigger_offset(charm_ids, int(ctx.get(DiceScoring.CTX_BLOCK_TRIGGERS, 0)))
	var crits := crit_offset
	# Laufender Auslösungszähler der Hand (Glieder zählen mit) - Photonengas.
	var triggers := trigger_offset
	var ball_bonus := EssenceEffects.ball_crit_bonus(scored, essences, charm_ids)
	var wild := DiceScoring.wild_slot(ctx) if charm_ids.has(Charm.POLARIZER) else -1
	var wild_eyes := DiceScoring.wild_value(key, dice, ctx, charm_ids) if wild >= 0 else 0
	# Lauf-/Etappenzustand wie in DiceScoring._base_and_mult - einmal je Hand gelesen.
	# Laufender REST der Energie wie in DiceScoring - der Tscherenkow verbrennt sie.
	var energy := circuit_energy - circuit_spent
	var energy_spent := circuit_spent
	var block_hands := int(ctx.get(DiceScoring.CTX_BLOCK_HANDS, 0))
	var first_hand := DiceScoring.first_hand_in(ctx)
	var volcanic := DiceScoring.volcanic_bonus_in(ctx, charm_ids)
	var discard_values := DiceScoring.discard_values_in(ctx)
	# Acetylen/Schneidbrenner zählen die Module, das Metronom die einmal
	# zündenden Würfel - beide stehen vor der Zählung fest.
	var part_count := ComboPartEffects.part_count(lit)
	var ends := ComboPartEffects.combo_ends(eye_slots, participating)
	var tail_slot: int = shape["tail_slot"]
	var singles: Array[int] = []
	if charm_ids.has(Charm.METRONOME):
		singles = DiceScoring.single_trigger_slots(eye_slots, dice, charm_ids, ctx, int(shape["echo_slot"]), tail_slot, participating, chip, rig, materials, key)

	# 1. Alles Getroffene, je Tiefe: feste Punkte + Kategorie-Mult, PUR.
	# Der Dreifache Boden reist NICHT stillschweigend in dieser Zahl mit - er
	# bekommt je Kopie einen eigenen Schritt, wie jeder Krit seinen eigenen
	# Einschlag bekommt. Er hebt nur die Basis; der Mult bleibt die reine Stufe.
	var base := 0.0
	var mult := 0.0
	var combo_falls: Array[Dictionary] = []
	for plates: Array[String] in ComboRows.falls_from(light) if row >= 0 else []:
		var fall := {"keys": plates, "base_add": 0.0, "mult_add": 0.0}
		for plate in plates:
			var own := DiceScoring.plate_add(ctx, plate, rig_growth)
			base += own[0]
			mult += own[1]
			fall["base_add"] += own[0]
			fall["mult_add"] += own[1]
		fall["base_after"] = base
		fall["mult_after"] = mult
		combo_falls.append(fall)
	var combo := {"base_add": base, "mult_add": mult}
	var combo_factor_steps: Array[Dictionary] = []
	var bottom_docks := CharmEffects.charm_indices_of(Charm.DOUBLE_BOTTOM, charm_ids)
	for dock in bottom_docks:
		var factor := CharmEffects.combo_factor([Charm.DOUBLE_BOTTOM] as Array[String], paths)
		base *= factor
		combo_factor_steps.append({
			"factor": factor,
			"charm_indices": [dock],
			"base_after": base,
			"mult_after": mult,
		})
	# 1b. Kombi-Module, je getroffenem Platz ein eigener Schritt.
	var part_steps: Array[Dictionary] = []
	for step in ComboPartEffects.combo_steps(lit, DiceScoring.starter_fires(ctx), participating.size()):
		var part_base := float(step["points"])
		var part_mult := float(step["mult"])
		base += part_base
		mult += part_mult
		part_steps.append({
			"row": int(step["row"]),
			"slot": int(step["slot"]),
			"part_id": String(step["id"]),
			"level": int(step["level"]),
			"base_add": part_base,
			"mult_add": part_mult,
			"base_after": base,
			"mult_after": mult,
		})
	# 1c. Meisterschritt des Dreifachen Bodens: Kombination samt Punkte-Modulen noch einmal, je Auslösung ein Schritt.
	var combo_repeat_steps: Array[Dictionary] = []
	var combo_repeats := CharmEffects.combo_repeats(charm_ids, paths)
	var round_base := base
	var round_mult := mult
	for n in combo_repeats:
		base += round_base
		mult += round_mult
		var dock_now: Array[int] = [bottom_docks[n / CharmEffects.DOUBLE_BOTTOM_REPEATS]]
		combo_repeat_steps.append({"charm_indices": dock_now, "base_add": round_base, "mult_add": round_mult,
			"base_after": base, "mult_after": mult})
	# LAUFENDE Werte der GANZEN Hand wie in DiceScoring._base_and_mult - die
	# Ansteckung (Miasma) schiebt Augen quer über die Reihe.
	var running_values: Array[int] = []
	for i in dice.size():
		running_values.append(raw[i] if i < raw.size() else dice[i])

	# 2. Würfel-Schritte in Reihen-Ordnung. Je Aktivierung: Augen + Material,
	# dann die würfelgebundenen Charms (additiv, dann Krits) - exakt die
	# Reihenfolge von DiceScoring._base_and_mult.
	var die_steps: Array[Dictionary] = []
	# Echo-Kammer: aus der GANZEN Wertung bestimmt, nicht aus dem Einzel-Slot unten.
	var echo_slot: int = shape["echo_slot"]
	for i in eye_slots:
		var info := DiceScoring.level_info_for(ctx, i)
		var level := MaterialEffects.level_in(info)
		var face_material: String = materials[i] if i < materials.size() else ""
		var essence_ids := EssenceEffects.set_at(essences, i)
		var in_combination := participating.has(i)
		# Phosphoreszenz kippt ihren Speicher als eigenen Basis-Eintrag aus - mit
		# Leuchtstoffröhre dazu den gespeicherten Mult.
		var phosphor := DiceScoring.phosphor_store_for(ctx, i)
		var phosphor_mult := DiceScoring.phosphor_mult_for(ctx, i)
		base += phosphor
		mult += phosphor_mult
		# Stand NACH der Auszahlung: gespeichert wird nur, was der Würfel in DIESEM
		# Zug selbst erarbeitet - der Speicher zahlt sich nie selbst nach.
		var base_before_die := base
		# Der Mult-Speicher zählt AUSSCHLIESSLICH, was dieser Würfel additiv
		# beisteuert (Material, Essenz, würfelgebundene Charms - auch an seinen
		# Gliedern). Ein Krit vervielfacht den laufenden Mult der ganzen Hand und
		# gehört darum NICHT dazu, sonst speicherte der Würfel fremde Arbeit.
		var mult_earned := 0.0
		# Die beiden Achsen wie in DiceScoring: der Würfel tritt die_count-mal an,
		# je Antritt zündet die obere Seite face_count-mal.
		var die_count := 1
		var face_count := 1
		var once_base := 0.0
		if has_die_bonus:
			die_count = MaterialEffects.die_trigger_count(i, charm_ids, echo_slot, essence_ids, at_boss,
				EssenceEffects.extra_activations(i, eye_slots, essences, charm_ids, dice, block_hands, paths)
				+ CharmEffects.extra_die_triggers(DiceScoring.equal_faces_for(ctx, i), charm_ids, paths, key, in_combination), eye_slots.size(), tail_slot,
				in_combination, chip, ends.x, ends.y, paths)
			face_count = MaterialEffects.face_trigger_count(dice[i], charm_ids, int(passed.get(i, 0))
				+ MaterialEffects.quartz_activations(face_material, MaterialEffects.level_in(info), charm_ids), essence_ids,
				paths, CharmEffects.sixes_before(i, eye_slots, dice))
		# Manometer: wie oft die ESSENZ wirkt - Krit, Wachstum und Glieder.
		var essence_repeat := EssenceEffects.essence_repeat_count(i, eye_slots, essences, charm_ids)
		# Röntgenlicht: sein Glied feuert je Würfel-Trigger - wie in DiceScoring.
		var essence_links := DiceScoring.essence_link_groups(ctx, i, die_count, essence_repeat,
			charm_ids, essence_ids)
		var rig_more := int(rig_extra.get(i, 0))
		# Würfelgebundene Charms dieses Slots: Betrag JE Zündung, weil der laufende
		# Wert ihn trägt. Die Kopfzeile des Schritts nennt die erste Zündung.
		var charm_base_once := 0.0
		var charm_mult_once := 0.0
		var die_charm_indices: Array[int] = []
		var crit_charm_indices: Array[int] = []
		# LAUFENDER Wert wie in DiceScoring._base_and_mult: Knochen/Glas wandeln den
		# PHYSISCHEN Wert (raw) ZWISCHEN den Zündungen, die Verwandlung liegt als
		# Linse darüber. Augen, Mult-Material und Material-Krit rechnen je Zündung
		# neu, alles andere bleibt. Die Kopfzeile trägt die ERSTE Zündung.
		var eye := EssenceEffects.eye_value_of(essence_ids, dice[i], charm_ids)
		var once_mult := 0.0
		var step_crit := 1.0
		var first_firing := true
		# Gruppen der WÜRFEL-Achse: je Trigger seine Seiten-Zündungen und das Röntgen-Glied.
		var groups: Array[Dictionary] = []
		for t in die_count + (1 if rig_more > 0 else 0):
			var firings: Array[Dictionary] = []
			for f in (face_count if t < die_count else rig_more):
				var shown := DiceScoring.shown_value(running_values[i], charm_ids, essence_ids)
				var eye_now := EssenceEffects.eye_value_of(essence_ids, shown, charm_ids) \
					+ EssenceEffects.trigger_eye_bonus_of(essence_ids, triggers) \
					+ EssenceEffects.combo_part_base_of(essence_ids, part_count) \
					+ EssenceEffects.discard_eye_bonus_of(essence_ids, discard_values, charm_ids) \
					+ EssenceEffects.firedamp_base_of(essence_ids, crits)
				triggers += 1
				var mult_now := 0.0
				# Bernstein zahlt die laufende Augenzahl, also je Zündung neu.
				var mat_base_now := 0.0
				# Material-Krit (Glas): zählt in crit_x mit, bekommt aber
				# keinen Charm-Index - er kommt vom Würfel, nicht von einem Dock-Pad.
				var mat_crit_now := 1.0
				if has_die_bonus:
					mat_base_now = float(MaterialEffects.base_bonus_once(i, materials, charm_ids, level, shown))
					mult_now = float(MaterialEffects.mult_once_for(face_material, shown, charm_ids, level)) \
						+ float(EssenceEffects.mult_bonus_of(essence_ids, paths)) \
						+ float(EssenceEffects.combo_part_mult_of(essence_ids, part_count, charm_ids))
					mat_crit_now = MaterialEffects.mult_crit_once_for(face_material, shown, charm_ids, level)
				base += eye_now
				base += mat_base_now
				mult += mult_now
				var base_die := base
				var mult_die := mult
				# Der Betrag der würfelgebundenen Charms folgt dem laufenden Wert;
				# gezielt wird weiter über die liegenden.
				var charm_base_now := 0.0
				var charm_mult_now := 0.0
				var charm_indices_now: Array[int] = []
				for j in charm_ids.size():
					var cb := float(CharmEffects.die_charm_base_at(j, i, key, dice, charm_ids, ctx, eye_slots, shown, materials, participating))
					var cm := float(CharmEffects.die_charm_mult_at(j, i, dice, charm_ids, ctx, shown))
					var ct := float(CharmEffects.die_charm_target_mult_at(j, i, dice, charm_ids, scored, shown, paths))
					base += cb
					mult += cm
					mult += ct
					if cb != 0.0 or cm + ct != 0.0:
						charm_base_now += cb
						charm_mult_now += cm + ct
						charm_indices_now.append(j)
				# Würfel-Teile reisen im Charm-Anteil, ihre Steckplätze blitzen.
				var fired := ComboPartEffects.firing_share(chip, in_combination)
				base += fired[0]
				mult += fired[1]
				charm_base_now += fired[0]
				charm_mult_now += fired[1]
				var part_slots_now: Array[int] = []
				for merged_slot in ComboPartEffects.firing_slots(chip, in_combination):
					part_slots_now.append(merged_slots[merged_slot])
				# Metronom und Stroboskop hängen an der Hand bzw. am Zündungszähler,
				# nicht am zustandslosen Hook - ihr Anteil reist trotzdem im Charm-
				# Anteil dieser Zündung, damit ihr Pad blitzt.
				var metronome_add := float(CharmEffects.metronome_base(i, singles, charm_ids))
				base += metronome_add
				if metronome_add > 0.0:
					charm_base_now += metronome_add
					_merge_indices(charm_indices_now, CharmEffects.charm_indices_of(Charm.METRONOME, charm_ids))
				var strobe_add := float(CharmEffects.strobe_mult(t * face_count + f, charm_ids))
				mult += strobe_add
				if strobe_add > 0.0:
					charm_mult_now += strobe_add
					_merge_indices(charm_indices_now, CharmEffects.charm_indices_of(Charm.STROBE, charm_ids))
				if first_firing:
					eye = eye_now
					once_base = mat_base_now
					once_mult = mult_now
					charm_base_once = charm_base_now
					charm_mult_once = charm_mult_now
					die_charm_indices = charm_indices_now
				mult_earned += mult_now + charm_mult_now
				var entry := {
					"value": shown,
					"base_add": eye_now + mat_base_now, "mult_add": mult_now,
					"base_after": base_die, "mult_after": mult_die,
					"charm_base_add": charm_base_now, "charm_mult_add": charm_mult_now,
					"die_charm_indices": charm_indices_now,
					"part_slots": part_slots_now,
				}
				entry["charm_base_after"] = base
				entry["charm_mult_after"] = mult
				# JEDER Krit ein eigener Schlag - Material, Essenz, dann jede Charm-
				# Position einzeln. Zwei Kopien schlagen zweimal, nie einmal mit
				# ihrem Produkt.
				var crit_steps: Array[Dictionary] = []
				var crit_once := 1.0
				# Härteofen: ab Stufe 3 schlägt der Material-Krit zweimal - zwei
				# eigene Schritte, nie einer im Quadrat.
				for _r in MaterialEffects.payoff_repeats(level, charm_ids):
					if is_equal_approx(mat_crit_now, 1.0):
						break
					crits += 1
					mult *= mat_crit_now
					crit_once *= mat_crit_now
					crit_steps.append(_crit_step(mat_crit_now, -1, base, mult, charm_ids, {"material": face_material, "level": level}))
				# Essenz-Krit in derselben Substufe; Ozon liest die Krits VOR der Salve.
				# Manometer: je Wiederholung ein EIGENER Schlag, nie einer im Quadrat -
				# und je Schlag der frische Energierest (Tscherenkow).
				var crits_before_essence := crits
				var spends_energy := EssenceEffects.spends_energy(essence_ids, charm_ids)
				for _e in essence_repeat:
					var essence_crit := EssenceEffects.crit_of(essence_ids, shown, crits_before_essence, ball_bonus,
						wild_eyes if i == wild else 0, charm_ids, energy,
						first_hand, volcanic, t == 0 and f == 0)
					if spends_energy and energy > 0:
						energy -= 1
						energy_spent += 1
					if is_equal_approx(essence_crit, 1.0):
						continue
					crits += 1
					mult *= essence_crit
					crit_once *= essence_crit
					crit_steps.append(_crit_step(essence_crit, -1, base, mult, charm_ids, {"essences": essence_ids}))
				var crit_indices_now: Array[int] = []
				for j in charm_ids.size():
					var cx := CharmEffects.die_charm_crit_at(j, i, dice, charm_ids, key, scored, shown, paths, t == 0 and f == 0)
					if is_equal_approx(cx, 1.0):
						continue
					crits += 1
					mult *= cx
					crit_once *= cx
					crit_indices_now.append(j)
					crit_steps.append(_crit_step(cx, j, base, mult, charm_ids))
				if first_firing:
					step_crit = crit_once
					crit_charm_indices = crit_indices_now
					first_firing = false
				entry["crit_steps"] = crit_steps
				entry["crit_charm_indices"] = crit_indices_now
				entry["crit_x"] = crit_once
				entry["crit_from_die"] = not is_equal_approx(mat_crit_now, 1.0)
				entry["base_after_crit"] = base
				entry["mult_after_crit"] = mult
				# Physischer Wert VOR der Wandlung - die Augen-Pips rechnen im
				# physischen Bereich, "value" ist die GEZÄHLTE (gezeigte) Zahl.
				entry["value_before"] = running_values[i]
				if has_die_bonus:
					running_values[i] = MaterialEffects.mutate_value_once(running_values[i], face_material, charm_ids, level, essence_ids, essence_repeat, 0, paths)
					# Ansteckung an derselben Stelle wie in DiceScoring: der Miasma-
					# Würfel gibt jetzt ab, die Mitwürfel tragen es in ihre nächste Zündung.
					var spread := MaterialEffects.spread_miasma_once(running_values, i, scored, essence_ids, charm_ids)
					if spread > 0:
						# Nur MITGESCHRIEBEN, nie noch einmal angewandt: spread_miasma_once
						# hat den Eigenverlust schon abgezogen und jeden anderen beschenkt.
						entry["miasma_amount"] = spread
						entry["miasma_self_loss"] = MaterialEffects.miasma_self_loss(spread, charm_ids, essence_ids)
						var recipients: Array[int] = []
						for other in scored:
							if other != i:
								recipients.append(other)
						entry["miasma_recipients"] = recipients
					# Bestrahlung an derselben Stelle wie in DiceScoring: das Radon
					# schiebt Augen auf jeden anderen gewerteten Würfel - dauerhaft.
					var radon := MaterialEffects.spread_radon_once(running_values, i, scored, essence_ids, charm_ids, essence_repeat)
					if radon > 0:
						entry["radon_amount"] = radon
						var irradiated: Array[int] = []
						for other in scored:
							if other != i:
								irradiated.append(other)
						entry["radon_recipients"] = irradiated
				# Physischer Wert NACH dieser Zündung: die Zahl auf dem Würfel wandert
				# mit (dauerhafte Änderung, also normal gefärbt - kein Vorschau-Grün).
				entry["value_after"] = running_values[i]
				firings.append(entry)
			# Glieder feuern EINMAL wie eine Zündung mit getauschter Seite - exakt
			# DiceScoring._base_and_mult.
			var links: Array[Dictionary] = []
			var links_now: Array = DiceScoring.essence_links_at(essence_links, t)
			for link in links_now:
				var link_value := CharmEffects.transform_value(int(link["value"]), charm_ids)
				var link_material := String(link["material"])
				var link_level := int(link.get("level", 1))
				var link_eye := link_value
				triggers += 1
				var link_base_once := 0.0
				var link_mult_once := 0.0
				var link_mat_crit := 1.0
				if has_die_bonus:
					link_base_once = float(MaterialEffects.base_once_for(link_material, charm_ids, link_level, link_value))
					link_mult_once = float(MaterialEffects.mult_once_for(link_material, link_value, charm_ids, link_level))
					link_mat_crit = MaterialEffects.mult_crit_once_for(link_material, link_value, charm_ids, link_level)
				base += link_eye
				base += link_base_once
				mult += link_mult_once
				var base_link := base
				var mult_link := mult
				var link_charm_base := 0.0
				var link_charm_mult := 0.0
				var link_charm_indices: Array[int] = []
				if has_die_bonus:
					for j in charm_ids.size():
						var lb := float(CharmEffects.die_charm_base_at(j, i, key, dice, charm_ids, ctx, eye_slots, link_value, materials, participating))
						var lm := float(CharmEffects.die_charm_mult_at(j, i, dice, charm_ids, ctx, link_value))
						var lt := float(CharmEffects.die_charm_target_mult_at(j, i, dice, charm_ids, scored, link_value, paths))
						base += lb
						mult += lm
						mult += lt
						if lb != 0.0 or lm + lt != 0.0:
							link_charm_base += lb
							link_charm_mult += lm + lt
							link_charm_indices.append(j)
				mult_earned += link_mult_once + link_charm_mult
				var link_entry := {
					"face": int(link["face"]), "material": link_material,
					"base_add": link_eye + link_base_once, "mult_add": link_mult_once,
					"base_after": base_link, "mult_after": mult_link,
					"charm_base_add": link_charm_base, "charm_mult_add": link_charm_mult,
					"die_charm_indices": link_charm_indices,
				}
				link_entry["charm_base_after"] = base
				link_entry["charm_mult_after"] = mult
				# Krits einzeln wie bei einer Zündung: erst das Material des Glieds,
				# dann jede Charm-Position für sich. Essenz-Krits gehören der oberen
				# Seite und fehlen hier.
				var link_crit_steps: Array[Dictionary] = []
				var link_crit := 1.0
				for _r in MaterialEffects.payoff_repeats(link_level, charm_ids):
					if is_equal_approx(link_mat_crit, 1.0):
						break
					crits += 1
					mult *= link_mat_crit
					link_crit *= link_mat_crit
					link_crit_steps.append(_crit_step(link_mat_crit, -1, base, mult, charm_ids, {"material": link_material, "level": link_level}))
				var link_crit_indices: Array[int] = []
				if has_die_bonus:
					for j in charm_ids.size():
						var lx := CharmEffects.die_charm_crit_at(j, i, dice, charm_ids, key, scored, link_value, paths)
						if is_equal_approx(lx, 1.0):
							continue
						crits += 1
						mult *= lx
						link_crit *= lx
						link_crit_indices.append(j)
						link_crit_steps.append(_crit_step(lx, j, base, mult, charm_ids))
				link_entry["crit_steps"] = link_crit_steps
				link_entry["crit_charm_indices"] = link_crit_indices
				link_entry["crit_x"] = link_crit
				link_entry["crit_from_die"] = not is_equal_approx(link_mat_crit, 1.0)
				link_entry["base_after_crit"] = base
				link_entry["mult_after_crit"] = mult
				links.append(link_entry)
			groups.append({"firings": firings, "links": links, "recursion": t >= die_count})
		die_steps.append({
			"slot": i,
			"phosphor_add": phosphor,
			"phosphor_mult_add": phosphor_mult,
			# Übergelaufen bliebe INF − INF = NaN im Speicher.
			"base_contribution": base - base_before_die if is_finite(base_before_die) else 0.0,
			"mult_contribution": mult_earned,
			"eye_add": eye,
			"mat_base_add": once_base,
			"mat_mult_add": once_mult,
			"charm_base_add": charm_base_once,
			"charm_mult_add": charm_mult_once,
			"crit_x": step_crit,
			"die_charm_indices": die_charm_indices,
			"crit_charm_indices": crit_charm_indices,
			"base_after": base,
			"mult_after": mult,
			"eye_charm_indices": _eye_charm_indices(raw[i], charm_ids),
			"die_triggers": groups,
		})

	# 2c. Krit-Module nach allen Würfeln, vor den statischen Charms - je Teil ein Schlag.
	var part_crit_steps: Array[Dictionary] = []
	for _round in 1 + combo_repeats:
		for step in ComboPartEffects.crit_steps(lit):
			var part_crit := float(step["crit_x"])
			crits += 1
			mult *= part_crit
			part_crit_steps.append({
				"row": int(step["row"]),
				"slot": int(step["slot"]),
				"part_id": String(step["id"]),
				"level": int(step["level"]),
				"crit_x": part_crit,
				"base_after": base,
				"mult_after": mult,
			})

	# 3. Statische Charm-Schritte strikt in Besitz-Reihenfolge: additive Boni
	# UND Faktoren der Position j wirken an ihrer Position - nie gesammelt am Ende.
	var charm_steps: Array[Dictionary] = []
	for j in charm_ids.size():
		var base_add := float(CharmEffects.charm_base_bonus_at(j, key, dice, participating, charm_ids, ctx))
		var mult_add := float(CharmEffects.mult_bonus_at(j, key, charm_ids, paths) \
			+ CharmEffects.charm_mult_bonus_at(j, key, dice, materials, charm_ids, ctx, participating, scored)) \
			+ CharmEffects.boot_mult_at(j, charm_ids, ctx)
		# Krit: eigener Hook, wirkt im Schritt als Mult-Faktor; crit_x bleibt
		# separat sichtbar, damit die UI Krits inszenieren kann.
		var crit_x := CharmEffects.charm_crit_at(j, dice, charm_ids, ctx, participating, key, scored, materials)
		if not is_equal_approx(crit_x, 1.0):
			crits += 1
		var mult_x := crit_x
		# Rampenlicht wertet nicht, braucht aber seinen Schritt: es hebt die
		# Kombination an SEINER Dock-Position, nicht nach dem Zählen.
		var spotlight := CharmEffects.spotlight_fires_at(j, key, charm_ids, ctx)
		if base_add == 0.0 and mult_add == 0.0 and is_equal_approx(mult_x, 1.0) and not spotlight:
			continue
		var base_before := base
		var mult_before := mult
		base = base + base_add
		mult = (mult + mult_add) * mult_x
		var step_indices: Array[int] = [j]
		var step := {
			"charm_indices": step_indices,
			"base_add": base_add, "mult_add": mult_add,
			"base_x": 1, "mult_x": mult_x, "crit_x": crit_x,
			"base_after": base, "mult_after": mult,
			"spotlight": spotlight,
			# Trinkgeldglas: auch der statische Krit zahlt seinen ×-Wert bar.
			"tip_money": CharmEffects.tip_money(crit_x, charm_ids),
		}
		# Hand-Charms mit Würfel-Bezug (Schlangenaugen, Zwillingsring) fächern
		# ihren Beitrag in Einzel-Pulse auf, damit die Animation je Würfel einen
		# Meteor schickt - aber nur, wenn die Pulse-Summe den Beitrag exakt
		# trifft (sonst Rückfall auf einen Meteor, nie falsche Zahlen).
		var pulses := _per_die_pulses(charm_ids[j], dice)
		if not pulses.is_empty():
			var sum_base := 0.0
			var sum_mult := 0.0
			for p in pulses:
				sum_base += float(p["base"])
				sum_mult += float(p["mult"])
			if sum_base == base_add and sum_mult == mult_add and is_equal_approx(mult_x, 1.0):
				var acc_base := base_before
				var acc_mult := mult_before
				for p in pulses:
					acc_base += float(p["base"])
					acc_mult += float(p["mult"])
					p["base_after"] = acc_base
					p["mult_after"] = acc_mult
				step["pulses"] = pulses
		charm_steps.append(step)
		# Zweiter Schlag derselben Position: eigener Schritt, nie das Produkt.
		var second_crit := CharmEffects.charm_second_crit_at(j, charm_ids, ctx)
		if not is_equal_approx(second_crit, 1.0):
			crits += 1
			mult *= second_crit
			charm_steps.append({"charm_indices": step_indices, "base_add": 0.0, "mult_add": 0.0, "base_x": 1,
				"mult_x": second_crit, "crit_x": second_crit, "base_after": base, "mult_after": mult, "spotlight": false,
				"tip_money": CharmEffects.tip_money(second_crit, charm_ids)})

	# 3a. Krit der Ebene (Aufwertung) hinter allen Charms: höchstens ein Schritt.
	var row_crit_steps: Array[Dictionary] = []
	var row_crit := DiceScoring.row_crit_in(ctx, key)
	if not is_equal_approx(row_crit, 1.0):
		crits += 1
		mult *= row_crit
		row_crit_steps.append({"row": row, "crit_x": row_crit, "base_after": base, "mult_after": mult})

	# 3b. Expansions ganz hinten, je Schritt mit eigenen Ständen.
	var expansion_steps: Array[Dictionary] = []
	var final_steps: Array[Dictionary] = []
	var final_x := 1.0
	if not rig.is_empty():
		for step: Dictionary in rig["steps"]:
			var base_before := base
			var mult_before := mult
			var base_add := DiceScoring.rig_base(float(step["base"]))
			base += base_add
			mult = (mult + float(step["mult"])) * float(step["x"])
			expansion_steps.append({"expansion": String(step["expansion"]), "patch": String(step["patch"]),
				"base_add": base_add, "mult_add": float(step["mult"]), "x": float(step["x"]),
				"base_before": base_before, "mult_before": mult_before, "base_after": base, "mult_after": mult})

	# 4. Verschmelzen: base × mult, die EINZIGE Rundung der Rechnung (aufgerundet).
	# Antimaterie kann die Basis negativ machen - geklemmt wie in DiceScoring.
	base = maxf(0.0, base)
	mult = maxf(1.0, mult)
	var merge_total := DiceScoring.merge_points(base, mult)
	var running := merge_total
	if not rig.is_empty():
		for step: Dictionary in rig["finals"]:
			var before := running
			final_x *= float(step["x"])
			running = DiceScoring.merge_points(base, mult, final_x)
			final_steps.append({"expansion": String(step["expansion"]), "patch": String(step["patch"]),
				"x": float(step["x"]), "value_before": before, "value_after": running,
				"total_before": before, "total_after": running})
	var total := DiceScoring.merge_points(base, mult, final_x)
	if not final_steps.is_empty():
		final_steps[final_steps.size() - 1]["total_after"] = total

	# 5. Nach-Schritte auf die fertige Punktzahl: der Urlader schluckt die erste Hand.
	var post_steps: Array[Dictionary] = []
	if bool(ctx.get(CharmEffects.CTX_MUTED, false)):
		total = 0.0
		post_steps.append({"charm_indices": CharmEffects.charm_indices_of(Charm.BOOTSTRAP, charm_ids),
			"total_add": 0.0, "total_x": 0.0, "total_after": 0.0})

	# Sicherheitsnetz: die echte Wertung gewinnt, falls die Schrittliste je
	# hinter einer DiceScoring-Änderung zurückbleibt.
	var expected := DiceScoring.score_category(key, raw, charm_ids, is_first_hand, materials, combo_parts, given_ctx)
	if total != expected and not (is_inf(total) and is_inf(expected)):
		push_warning("ScoreBreakdown weicht von DiceScoring ab (%s statt %s) - Schrittliste veraltet?" % [format_points(total), format_points(expected)])
		total = expected

	return {
		"key": key,
		"light": light,
		"row": row,
		"participating": participating,
		"eye_slots": eye_slots,
		"combo": combo,
		"combo_falls": combo_falls,
		# Ein Schritt je Kopie des Dreifachen Bodens, direkt hinter der Kombination.
		"combo_factor_steps": combo_factor_steps,
		# Je weiterer Auslösung der Kombination ein Schritt, hinter ihren Modulen.
		"combo_repeat_steps": combo_repeat_steps,
		# Ein Schritt je Kombi-Modul, in Fallfolge.
		"part_steps": part_steps,
		"die_steps": die_steps,
		"part_crit_steps": part_crit_steps,
		"charm_steps": charm_steps,
		"row_crit_steps": row_crit_steps,
		"base": base,
		"mult": mult,
		"merge_total": merge_total,
		"expansion_steps": expansion_steps,
		"final_steps": final_steps,
		"post_steps": post_steps,
		"total": total,
		# Was das Nehmen fürs Rig braucht (Auswahl-Indizes, remap_breakdown_to_slots setzt sie um).
		"rig": _rig_take_info(rig),
		# Was diese Hand an Auslösungen und Krits gebracht hat (ohne den Vorlauf der
		# Etappe): GameRun schreibt beides fort, Dunkelkammer und Gewitterfront lesen
		# es in der nächsten Hand als Startstand.
		"triggers": triggers - trigger_offset,
		"crits": crits - crit_offset,
		# Energie, die Parallelschaltungen und der Tscherenkow in dieser Hand
		# gezogen haben - gebucht wird
		# sie beim Nehmen (TakeReport.energy_spent), wie das Trinkgeld.
		"energy_spent": energy_spent,
	}

static func _rig_take_info(rig: Dictionary) -> Dictionary:
	if rig.is_empty():
		return {}
	return {"passed": rig["passed"], "extra": rig["extra"], "install": rig["install"], "hits": rig["hits"],
		"growth_all": rig["growth_all"], "materials": rig["materials"], "chain": rig["chain"],
		"threads": rig["threads"]}

## Hängt das Geld EINZELNER Zündungen an die Schrittliste: MaterialEffects plant
## es in derselben Verschachtelung, die der Zug läuft, die Zeremonie zahlt es im
## Moment der Zündung. Ohne Plan-Eintrag bleibt "money" schlicht ungesetzt (0).
## Der Plan spricht in denselben Indizes wie die Schrittliste - vor dem
## Rückrechnen auf echte Slots anhängen, dann reist das Geld mit.
static func attach_activation_money(breakdown: Dictionary, plan: Dictionary) -> void:
	for step: Dictionary in breakdown.get("die_steps", []):
		var slot: int = step["slot"]
		if not plan.has(slot):
			continue
		var entry: Dictionary = plan[slot]
		var groups: Array = entry["groups"]
		var trigger_steps: Array = step["die_triggers"]
		for t in mini(groups.size(), trigger_steps.size()):
			var group: Dictionary = groups[t]
			var trigger: Dictionary = trigger_steps[t]
			_assign_money(trigger["firings"], group["firings"])
			_assign_money(trigger["links"], group["links"])

## Das gesamte Trinkgeld einer Hand: die Summe aller "tip_money" der Schrittliste.
## NUR eine Bilanz - gebucht wird jedes Paket bei seiner Ankunft, und zwar genau
## dort, wo sein Krit einschlägt.
static func tip_money_total(breakdown: Dictionary) -> int:
	var total := 0
	for step: Dictionary in breakdown.get("die_steps", []):
		for group: Dictionary in step.get("die_triggers", []):
			total += _tip_in(group["firings"]) + _tip_in(group["links"])
	for step: Dictionary in breakdown.get("charm_steps", []):
		total += int(step.get("tip_money", 0))
	return total

static func _tip_in(entries: Array) -> int:
	var total := 0
	for entry: Dictionary in entries:
		for crit: Dictionary in entry.get("crit_steps", []):
			total += int(crit.get("tip_money", 0))
	return total

static func _assign_money(entries: Array, amounts: Array) -> void:
	for k in mini(entries.size(), amounts.size()):
		entries[k]["money"] = int(amounts[k])

## Nimmt Besitz-Positionen in eine bestehende Liste auf und hält sie dock-sortiert.
static func _merge_indices(into: Array[int], extra: Array[int]) -> void:
	for j in extra:
		if not into.has(j):
			into.append(j)
	into.sort()

## Ein einzelner Krit-Schlag einer Zündung. charm_index < 0 = der Schlag kommt vom
## Würfel selbst und nennt seine Ursache: {material, level} oder {essences}.
static func _crit_step(crit_x: float, charm_index: int, base_after: float, mult_after: float, charm_ids: Array[String] = [], cause := {}) -> Dictionary:
	var indices: Array[int] = []
	if charm_index >= 0:
		indices.append(charm_index)
	var step := {
		"crit_x": crit_x,
		"charm_indices": indices,
		"from_die": charm_index < 0,
		"base_after": base_after,
		"mult_after": mult_after,
		# Trinkgeldglas: der Einschlag zahlt seinen ×-Wert bar. NUR gemeldet - die
		# Zeremonie bucht ihn Paket für Paket bei Ankunft.
		"tip_money": CharmEffects.tip_money(crit_x, charm_ids),
	}
	step.merge(cause)
	return step

## EINE Formatregel für jede gedruckte Mult-Zahl, seit Krits Bruchzahlen sein
## dürfen: höchstens zwei Nachkommastellen, nachlaufende Nullen und das ".0"
## fallen weg ("2", "1.5", "2.25").
static func format_number(value: float) -> String:
	if is_nan(value) or is_inf(value) or absf(value) >= POINTS_SCIENTIFIC_FROM:
		return format_points(value)
	var text := "%.2f" % value
	if text.contains("."):
		text = text.rstrip("0").rstrip(".")
	return text

## Additiver Betrag im deutschen Text: „2,5“.
static func format_add(value: float) -> String:
	var text := format_number(value)
	return text.replace(".", ",") if absf(value) < POINTS_SCIENTIFIC_FROM else text

static func format_mult(value: float) -> String:
	return "×%s" % format_number(value)

## Zerlegt den Beitrag eines Hand-Charms MIT Würfel-Bezug in Einzel-Pulse
## {slot, base, mult} für die Meteor-je-Würfel-Animation - würfelgebundene Charms
## feuern in den Würfel-Schritten. Aktuell trägt kein Charm hier etwas ein (der
## Zwillingsring kritet seit 2026-08-15 am Dock-Pad); die Bühne bleibt für den
## nächsten. Der Aufrufer prüft zusätzlich, dass die Pulse-Summe passt.
static func _per_die_pulses(_charm_id: String, _dice: Array[int]) -> Array[Dictionary]:
	var pulses: Array[Dictionary] = []
	return pulses

## Besitz-Positionen, die den Augen-Beitrag dieses ROHEN Werts verändern
## (Leave-one-out über Verwandlung + Basispunkt-Anpassung).
static func _eye_charm_indices(value: int, charm_ids: Array[String]) -> Array[int]:
	var full := _eye_contribution(value, charm_ids)
	var result: Array[int] = []
	if full == value:
		return result
	for j in charm_ids.size():
		var without: Array[String] = []
		for k in charm_ids.size():
			if k != j:
				without.append(charm_ids[k])
		if _eye_contribution(value, without) != full:
			result.append(j)
	return result

static func _eye_contribution(value: int, charm_ids: Array[String]) -> int:
	return CharmEffects.transform_value(value, charm_ids)
