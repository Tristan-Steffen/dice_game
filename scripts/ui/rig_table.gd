class_name RigTable
extends RefCounted
## Reine Auskünfte für die Expansions am Tisch; scene_root inszeniert sie. Ansage-Entwurf,
## Marken der Kombinations-Zeilen, Quelle eines Wertungs-Schritts im Feld, Farben, Notizen und das Datenblatt des Felds.

## Eigene Marke der Ansage: nicht Gold (Auswahl), nicht eine Wertungsfarbe.
const CALL_COLOR := Color("4d8dff")
const CALL_DONE := Color(0.55, 0.6, 0.68)
const CLOSED_ACCENT := Color(0.6, 0.62, 0.7)

## Der Entwurf der Ansage nach einem Klick auf key: eine Ansage ersetzt, drei schalten um
## (eine vierte verdrängt die älteste).
static func toggle_call(draft: Array, key: String, need: int) -> Array[String]:
	var out: Array[String] = []
	out.assign(draft)
	if need <= 1:
		out.assign([key])
		return out
	if out.has(key):
		out.erase(key)
		return out
	out.append(key)
	while out.size() > need:
		out.pop_front()
	return out

## Marken der Kombinations-Zeilen: key -> {text, color}. Vor dem ersten Wurf zeigt sie den Entwurf.
static func call_marks(run: GameRun, draft: Array) -> Dictionary:
	var out := {}
	if run == null:
		return out
	var rig := run.rig
	if rig.has(Expansion.PROGNOSE):
		var model := rig.sum(Patch.MODEL_SIZE)
		if rig.firmware(Patch.AUTOPILOT):
			var auto := run.autopilot_call()
			if auto != "":
				out[auto] = {"text": "AUTOPILOT ×" + Patch.number(ExpansionRig.AUTOPILOT_FACTOR + model), "color": CALL_COLOR}
		else:
			var keys: Array = rig.calls if run.rig_round_thrown else draft
			for k in keys:
				var x := ExpansionRig.call_factor(String(k)) + model
				if rig.firmware(Patch.ENSEMBLE):
					x *= ExpansionRig.ENSEMBLE_FACTOR
					if rig.ensemble_used.has(String(k)):
						out[k] = {"text": "ANSAGE ERFÜLLT", "color": CALL_DONE}
						continue
				out[k] = {"text": "ANSAGE ×" + Patch.number(x), "color": CALL_COLOR}
	if rig.firmware(Patch.MONOCHROME) and rig.mono_key != "":
		var k := rig.mono_key
		var text := "MONOCHROM ×" + Patch.number(ExpansionRig.MONO_FACTOR)
		out[k] = {"text": (String(out[k]["text"]) + " · " + text) if out.has(k) else text, "color": CALL_COLOR}
	return out

## Steckplatz des ersten Exemplars eines Patches (−1 = Maschine).
static func patch_slot(rig: ExpansionRig, expansion_id: String, patch_id: String) -> int:
	var e := rig.get_expansion(expansion_id) if rig != null else null
	if e == null or patch_id == "":
		return -1
	for i in e.slots.size():
		if e.slots[i] != null and e.slots[i].id == patch_id:
			return i
	return -1

## Ein Schluß-Faktor: Gewinn grün, Verlust rot.
static func factor_tint(x: float) -> Color:
	return CasinoStyle.GREEN if x >= 1.0 else CasinoStyle.RED

## Das DATENBLATT eines Platzes für die Grube: {title, sub, rule, live: [{text, color}], rows: [{name, effect,
## tag, color, firmware, count, empty}] × 5 (verschlossen: keine), empty, focus, headline}. slot −1 = Maschine.
static func sheet(run: GameRun, place: int, slot := -1, headline := "") -> Dictionary:
	if run == null or place < 0 or place >= ExpansionRig.MAX_OWNED:
		return {}
	if place >= run.rig.owned.size():
		return {"title": "Boss %d" % (place + 1), "sub": "Expansion · noch verschlossen",
			"rule": "Boss %d bringt die Wahl einer Expansion." % (place + 1), "live": [], "rows": [], "empty": true,
			"focus": -1, "headline": headline}
	var e := run.rig.owned[place]
	var lines := run.rig.explain(e, {"money": run.money, "gems": run.pot.value(), "fumbles": run.leg_fumbles, "postponed": run.postponed,
		"sitting_out": run.sitting_out_block(), "sitting_out_next": run.sit_out_next})
	var seen: Array[String] = []
	for p in e.slots:
		if p != null and not seen.has(p.id):
			seen.append(p.id)
	# explain: Regel, Zustand, dann je Patch-Sorte eine Zeile in Platzfolge.
	var state_end := maxi(1, lines.size() - seen.size())
	var live: Array = []
	for i in range(1, state_end):
		var text := lines[i]
		if e.id == Expansion.PROGNOSE and text.begins_with("Ansage: "):
			text = _call_line(run.rig)
		live.append({"text": text, "color": _live_color(run, e.id, text)})
	var rows: Array = []
	var used := 0
	var first := {}
	for s in e.slots.size():
		var p: Patch = e.slots[s]
		if p == null:
			rows.append({"name": "frei", "effect": "", "tag": "", "color": CLOSED_ACCENT, "firmware": false,
				"count": 0, "empty": true})
			continue
		used += 1
		var n := 1 if p.is_firmware else e.count(p.id)
		var effect := p.text()
		if first.has(p.id):
			effect = "zählt zu Platz %d" % (int(first[p.id]) + 1)
		elif not p.is_firmware and (n > 1 or p.id == Patch.BRANCHING or p.id == Patch.TAIL_CALL):
			var label := ("%d× %s" % [n, p.display_name]) if n > 1 else p.display_name
			effect = _summed(lines, state_end + seen.find(p.id), label, p, run.rig)
		if not first.has(p.id):
			first[p.id] = s
		rows.append({"name": p.display_name, "effect": effect,
			"tag": Patch.FIRMWARE_NAME if p.is_firmware else Patch.rarity_name(p.rarity),
			"color": ExpansionBody.FIRMWARE_COLOR if p.is_firmware else Patch.rarity_color(p.rarity),
			"firmware": p.is_firmware, "count": n, "empty": false})
	return {"title": e.display_name, "sub": "Expansion · %d von %d Plätzen" % [used, e.slots.size()], "rule": e.rule,
		"live": live, "rows": rows, "empty": false, "focus": clampi(slot, -1, e.slots.size() - 1), "headline": headline}

## „Ansage: Full House ×3“: jede Ansage mit ihrem Faktor wie an der Marke der Zeile.
static func _call_line(rig: ExpansionRig) -> String:
	var parts: Array[String] = []
	for k in rig.calls:
		var x := ExpansionRig.call_factor(k) + rig.sum(Patch.MODEL_SIZE)
		if rig.firmware(Patch.ENSEMBLE):
			x *= ExpansionRig.ENSEMBLE_FACTOR
		parts.append("%s ×%s%s" % [DiceScoring.label_for(k), Patch.number(x), " ✓" if rig.ensemble_used.has(k) else ""])
	return "Ansage: " + ", ".join(parts)

## Die summierte Wirkung aus der Zeile von explain, sonst aus der Summe des Rigs.
static func _summed(lines: Array[String], at: int, label: String, p: Patch, rig: ExpansionRig) -> String:
	var prefix := label + ": "
	if at >= 0 and at < lines.size() and lines[at].begins_with(prefix):
		return lines[at].substr(prefix.length())
	return Patch.text_for(p.id, rig.sum(p.id))

## Ansage blau, Schulden rot, Verbrauchtes gedämpft, sonst ruhig.
static func _live_color(run: GameRun, expansion_id: String, text: String) -> Color:
	if (expansion_id == Expansion.PROGNOSE and (text.begins_with("Ansage") or text.begins_with("Autopilot"))) \
			or text.begins_with("Monochrom"):
		return CALL_COLOR
	if text.begins_with("Schulden") and run.money < 0:
		return CasinoStyle.RED
	if text.ends_with("verbraucht.") or text.ends_with("fehlt."):
		return CasinoStyle.CARD_MALUS
	return CasinoStyle.CREAM

## Notizen des Rundenbeginns aus GameRun.rig_round_begin und last_wraparound.
static func round_begin_notes(report: Dictionary, wrap: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if int(report.get("forgiven", 0)) > 0:
		out.append("Overflow: $%d Schulden erlassen" % int(report["forgiven"]))
	if int(report.get("money", 0)) > 0:
		out.append("Overflow: +$%d" % int(report["money"]))
	if int(report.get("energy", 0)) > 0:
		out.append("Umbuchung: +%d Energie" % int(report["energy"]))
	var pot_added := int(report.get("pot_added", 0))
	if pot_added > 0:
		out.append("Archiv: Topf +%d Wert" % pot_added)
	if not wrap.is_empty():
		out.append("Wraparound: −$%d → $%d" % [-int(wrap.get("from", 0)), int(wrap.get("to", 0))])
	return out
