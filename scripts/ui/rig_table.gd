class_name RigTable
extends RefCounted
## Reine Auskünfte für die Expansions am Tisch; scene_root inszeniert sie. Ansage-Entwurf,
## Marken der Kombi-Chips, Quelle eines Wertungs-Schritts im Feld, Farben, Notizen und der Tooltip des Felds.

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

## Marken der Kombi-Chips: key -> {text, color}. Vor dem ersten Wurf zeigt sie den Entwurf.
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

## Tooltip des Felds: {title, body, accent}; slot −1 = Maschine bzw. Deckel.
static func field_tip(run: GameRun, place: int, slot: int) -> Dictionary:
	if run == null or place < 0 or place >= ExpansionRig.MAX_OWNED:
		return {}
	if place >= run.rig.owned.size():
		return {"title": "Boss %d" % (place + 1), "body": "Unter dem Deckel wartet eine Expansion: der Sieg über Boss %d bringt die Wahl." % (place + 1),
			"accent": CLOSED_ACCENT}
	var e := run.rig.owned[place]
	if slot >= 0 and slot < e.slots.size():
		var p: Patch = e.slots[slot]
		if p == null:
			return {"title": "Freier Steckplatz", "body": "%s · Patches gibt es nur im Laden." % e.display_name,
				"accent": CLOSED_ACCENT}
		var head := "Firmware" if p.is_firmware else Patch.rarity_name(p.rarity)
		return {"title": p.display_name, "body": "%s · %s\n%s" % [head, e.display_name, p.text()],
			"accent": ExpansionBody.FIRMWARE_COLOR if p.is_firmware else Patch.rarity_color(p.rarity)}
	var lines := run.rig.explain(e, {"money": run.money, "pot_worth": run.pot.worth(), "streak_steps": run.pot.steps})
	return {"title": e.display_name, "body": "\n".join(lines), "accent": CasinoStyle.CREAM}

## Notizen des Rundenbeginns aus GameRun.rig_round_begin und last_wraparound.
static func round_begin_notes(report: Dictionary, wrap: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if int(report.get("forgiven", 0)) > 0:
		out.append("Overflow: $%d Schulden erlassen" % int(report["forgiven"]))
	if int(report.get("money", 0)) > 0:
		out.append("Overflow: +$%d" % int(report["money"]))
	if int(report.get("energy", 0)) > 0:
		out.append("Umbuchung: +%d Energie" % int(report["energy"]))
	var pot_money := int(report.get("pot_money", 0))
	var pot_energy := int(report.get("pot_energy", 0))
	if pot_money > 0 or pot_energy > 0:
		var parts: Array[String] = []
		if pot_money > 0:
			parts.append("+$%d" % pot_money)
		if pot_energy > 0:
			parts.append("+%d Energie" % pot_energy)
		out.append("Archiv: Topf " + ", ".join(parts))
	if not wrap.is_empty():
		out.append("Wraparound: −$%d → $%d" % [-int(wrap.get("from", 0)), int(wrap.get("to", 0))])
	return out
