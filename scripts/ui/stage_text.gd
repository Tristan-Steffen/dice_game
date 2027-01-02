class_name StageText
extends RefCounted
## Alle Texte der Etappe als reine Funktion von GameRun.stage_state(), der Vorschau einer Hand (GameRun.preview_hand, dazu
## facts aus hand_facts) und der Belege. Punkte gehen bis 1e150 und nie durch int.

const TONE_CALM := "calm"
const TONE_ASK := "ask"
const TONE_DANGER := "danger"
const TONE_GOOD := "good"

const LOST_WORD := "LAUF VERLOREN"
const BOSS_WON_WORD := "BOSS BESIEGT"
const WORTHLESS := "Zählt nicht"
const COUNT_WORDS: Array[String] = ["kein", "ein", "zwei", "drei", "vier", "fünf", "sechs", "sieben", "acht", "neun",
	"zehn", "elf", "zwölf"]

# --- Zahlen und Wörter ---------------------------------------------------------------

static func points(value: float) -> String:
	if value >= 1000000.0:
		return BigNumber.short(value)
	return BigNumber.grouped(int(ceilf(value - 0.001)))

static func _counted(count: int, one: String, many: String) -> String:
	return "1 " + one if count == 1 else "%s %s" % [BigNumber.grouped(count), many]

static func hands(count: int) -> String:
	return _counted(count, "Hand", "Hände")

static func stages(count: int) -> String:
	return _counted(count, "Etappe", "Etappen")

static func pieces(count: int) -> String:
	return _counted(count, "Stück", "Stücke")

static func lamps(count: int) -> String:
	return _counted(count, "Lampe", "Lampen")

static func rows(count: int) -> String:
	return _counted(count, "Reihe", "Reihen")

static func bits(count: int) -> String:
	return _counted(count, "Bit", "Bits")

static func percent(share: float) -> String:
	return "%d %%" % roundi(share * 100.0)

static func count_word(count: int) -> String:
	return COUNT_WORDS[count] if count >= 0 and count < COUNT_WORDS.size() else str(count)

static func times(count: int) -> String:
	return ["nie", "einmal", "zweimal", "dreimal"][count] if count <= 3 else "%dmal" % count

# --- Der Stand -----------------------------------------------------------------------

## Die Hände einer ganzen Etappe.
static func stage_hands() -> int:
	return GameRun.BLOCK_COUNT * GameRun.USES_PER_BLOCK

static func running(state: Dictionary) -> bool:
	return String(state.get("phase", "")) == "running"

static func at_boss(state: Dictionary) -> bool:
	return running(state) and bool(state.get("boss", false))

static func hub_of(state: Dictionary) -> Dictionary:
	return state.get("hub", {})

## Alle vier Bosse sind besiegt.
static func run_won(state: Dictionary) -> bool:
	var plates: Array = state.get("quarters", [])
	return not plates.is_empty() and String(plates.back()["state"]) == "done"

## Ist die Zugabe die nächste oder laufende Hand?
static func encore_open(state: Dictionary) -> bool:
	return String(state.get("encore", "")) == GameRun.ENCORE_OPEN

## Die Hände im Kopf des Hubs: [Zahl, Wort, Ton], [] = es läuft keine Etappe.
static func hands_figure(state: Dictionary) -> Array:
	if not running(state):
		return []
	var left := int(state.get("hands_left", 0))
	return [str(left), "Zugabe" if encore_open(state) else ("Hand" if left == 1 else "Hände"),
		TONE_DANGER if left <= 2 and at_boss(state) and not bool(state.get("secured", false)) else TONE_CALM]

## „Etappe 4 von 12 · Viertel 2“, am Boss „Etappe 6 von 12 · Boss 2“.
static func header(state: Dictionary) -> String:
	var number := int(state.get("number", 1)) if running(state) else int(state.get("next", state.get("number", 1)))
	var quarter := (number - 1) / Stage.PER_QUARTER + 1
	return "Etappe %d von %d · %s %d" % [number, int(state.get("last", Stage.LAST_STAGE)),
		"Boss" if number % Stage.PER_QUARTER == 0 else "Viertel", quarter]

## Die Zeile über der Boss-Kette.
static func boss_title(state: Dictionary) -> String:
	if run_won(state):
		return "ALLE BOSSE BESIEGT"
	var away := int(state.get("to_boss", 0))
	if at_boss(state) or away <= 0:
		return "BOSS"
	if away == 1 and not running(state):
		return "NÄCHSTE ETAPPE: BOSS"
	return "BOSS IN %s" % stages(away).to_upper()

## „6 / 16“: gezeigte Lampen gegen die Länge des Bosses.
static func boss_count(state: Dictionary, lit: int) -> String:
	return "%d / %d" % [lit, int(hub_of(state).get("boss_length", 0))]

## „8 – 12“.
static func widths_text(widths: Array) -> String:
	return str(widths[0]) if widths.size() == 1 else "%d – %d" % [int(widths[0]), int(widths.back())]

## Die Zeile zur Wahl der Breite: „12 Lampen breit · 3 Stücke je Reihe“.
static func width_line(offer: Dictionary) -> String:
	return "%s breit · %s je Reihe" % [lamps(int(offer["width"])), pieces(int(offer["pieces"]))]

# --- Eine Hand -----------------------------------------------------------------------

static func loses(preview: Dictionary) -> bool:
	return String(preview.get("lost_reason", "")) != ""

static func hand_points(preview: Dictionary) -> float:
	return float((preview.get("receipt", {}) as Dictionary).get("points", 0.0))

## Urlader: der Mult, den er aus dieser Hand speichert (0 = er tut es nicht).
static func boot_mult(preview: Dictionary) -> float:
	return float((preview.get("facts", {}) as Dictionary).get("boot_mult", 0.0))

static func boot_text(preview: Dictionary) -> String:
	return "der Urlader speichert +%s Mult" % ScoreBreakdown.format_add(boot_mult(preview))

## „271 + 432 = 703“, ohne vorigen Rest nur die Punkte.
static func sum_text(receipt: Dictionary) -> String:
	var before := float(receipt["before"])
	var gain := float(receipt["points"])
	return "%s + %s = %s" % [points(before), points(gain), points(before + gain)] if before >= 1.0 else points(gain)

## Was die Hand schreibt: „271 + 432 = 703: zehn Lampen, die Reihe reißt ab“, sonst wie viele Lampen noch fehlen.
static func receipt_text(receipt: Dictionary) -> String:
	var number := BitTower.length_of(float(receipt["before"]) + float(receipt["points"]))
	if receipt.has("length"):
		var short := int(receipt["length"]) - int(receipt["gold"]) - BitTower.length_of(float(receipt["after"]))
		return "%s: %s" % [sum_text(receipt), _lamp_words(number) + ", geschafft" if bool(receipt["beaten"]) else "noch " + lamps(maxi(0, short))]
	var torn := int(receipt["torn"])
	if torn == 1:
		return "%s: %s, die Reihe reißt ab" % [sum_text(receipt), _lamp_words(number)]
	if torn > 1:
		return "%s: %s Reihen reißen ab" % [sum_text(receipt), count_word(torn)]
	var steps: Array = receipt["steps"]
	var width := int(steps.back()["width"]) if not steps.is_empty() else 0
	return "%s: noch %s" % [sum_text(receipt), lamps(maxi(0, width - BitTower.length_of(float(receipt["after"]))))]

static func _lamp_words(count: int) -> String:
	return "eine Lampe" if count == 1 else "%s Lampen" % count_word(count)

## Was die Hand einbringt: „2 Reihen · 4 Stücke · 20 Bits · $9“ ("" = nichts).
static func gain_text(receipt: Dictionary) -> String:
	var said: Array[String] = []
	var loot := 0
	for step: Dictionary in receipt.get("steps", []):
		if bool(step["tears"]):
			loot += (step["prizes"] as Array).size() * int(step.get("copies", 1))
	if bool(receipt.get("beaten", false)) and int(receipt["bits"]) > 0:
		loot = (receipt.get("prizes", []) as Array).size()
	if int(receipt["torn"]) > 0:
		said.append(rows(int(receipt["torn"])))
	if loot > 0:
		said.append(pieces(loot))
	if int(receipt.get("bits", 0)) > 0:
		said.append(bits(int(receipt["bits"])))
	if int(receipt.get("money", 0)) > 0:
		said.append("$%d" % int(receipt["money"]))
	return " · ".join(said)

## Die Zeile der Grube zu einer Vorschau: {question, tone}; {} = es liegt keine.
static func pit_card(preview: Dictionary) -> Dictionary:
	if preview.is_empty():
		return {}
	if boot_mult(preview) > 0.0:
		return {"question": "Keine Punkte: %s" % boot_text(preview), "tone": TONE_ASK}
	if hand_points(preview) <= 0.0:
		return {"question": WORTHLESS, "tone": TONE_DANGER}
	var receipt: Dictionary = preview["receipt"]
	var won := int(receipt["torn"]) > 0 or bool(receipt.get("beaten", false))
	return {"question": receipt_text(receipt), "tone": TONE_DANGER if loses(preview) else (TONE_GOOD if won else TONE_ASK)}

static func pit_number(value: float) -> String:
	return "1 PUNKT" if is_equal_approx(value, 1.0) else "%s PUNKTE" % points(value)

## Was der nächste Fumble kostet: am Turm löscht er die angefangene Reihe, am Boss nimmt er nur die Hand.
static func fumble_line(state: Dictionary) -> String:
	if at_boss(state) or float((state.get("tower", {}) as Dictionary).get("value", 0.0)) < 1.0:
		return "Fumble: nur die Hand"
	return "Fumble: Hand weg, die Reihe geht aus"

## Eine Zeile des Handprotokolls: [Nummer, Punkte, was sie brachte, Ton].
static func hand_row(i: int, hand: Dictionary) -> Array:
	if bool(hand["fumble"]):
		return [str(i + 1), "Fumble", "", TONE_DANGER]
	var said: Array[String] = []
	if int(hand.get("rows", 0)) > 0:
		said.append(rows(int(hand["rows"])))
	if int(hand.get("bits", 0)) > 0:
		said.append(bits(int(hand["bits"])))
	return [str(i + 1), points(float(hand["points"])), " · ".join(said), TONE_CALM]

# --- Urteil ------------------------------------------------------------------------

## „Der Boss steht noch: 52 von 64 Lampen.“
static func lost_text(state: Dictionary) -> String:
	var chain: Dictionary = state.get("chain", {})
	if chain.is_empty():
		return "Der Boss steht noch."
	var reached := mini(int(chain["length"]), int(chain["gold"]) + BitTower.length_of(float(chain["value"])))
	return "Der Boss steht noch: %d von %d Lampen." % [reached, int(chain["length"])]

## Die Rückfrage vor dem Beenden, solange Hände übrig sind ({} = sofort beenden).
static func finish_card(state: Dictionary) -> Dictionary:
	var left := int(state.get("hands_left", 0))
	if not bool(state.get("can_finish", false)) or left <= 0:
		return {}
	var said := "%s: +%d Energie" % ["1 Hand bleibt" if left == 1 else "%d Hände bleiben" % left, int(state.get("finish_energy", left))]
	if encore_open(state):
		said = "Die Zugabe verfällt ohne Energie"
	if float((state.get("tower", {}) as Dictionary).get("value", 0.0)) >= 1.0:
		said += " · was noch hängt, verfällt"
	return {"headline": "ETAPPE BEENDEN?", "question": said, "tone": TONE_ASK}

## Der Kopf der Auszahlung aus GameRun.last_win; ungespielte Hände stehen in einer zweiten Zeile.
static func win_text(win: Dictionary) -> String:
	if win.is_empty():
		return ""
	var said: Array[String] = ["Boss %d besiegt" % int(win["quarter"]) if bool(win["boss"]) else "Etappe %d geschafft" % int(win["number"])]
	if int(win.get("rows", 0)) > 0:
		said.append(rows(int(win["rows"])))
	if int(win.get("bits", 0)) > 0:
		said.append(bits(int(win["bits"])))
	if int(win.get("money", 0)) > 0:
		said.append("$%d" % int(win["money"]))
	var out := " · ".join(said)
	var spare := int(win.get("hands", 0))
	if spare > 0:
		out += "\n%s ungespielt: +%d Energie" % [hands(spare), int(win["energy"])]
		if int(win["energy"]) < spare:
			out += ", der Speicher ist voll"
	return out

# --- Stücke ------------------------------------------------------------------------

## Was ein Stück tut, für die Auskunft der Grube.
static func item_body(item: Dictionary) -> String:
	var tier := Pack.rarity_name(int(item.get("tier", 0))).capitalize()
	match String(item.get("kind", "")):
		PotPrize.ITEM_PART:
			return "%s · Modul\n%s" % [tier, PathText.part_hover(item["part"])]
		PotPrize.ITEM_CHARM:
			return "%s · Charm\n%s" % [tier, PathText.charm_hover(item["charm"])]
		PotPrize.ITEM_MONEY, PotPrize.ITEM_ENERGY, PotPrize.ITEM_POWERBANK, PotPrize.ITEM_PROJECTOR:
			return "%s · %s\n%s" % [tier, PotPrize.KIND_NAMES[item["kind"]], item_effect(item)]
	var pack: Pack = item.get("pack")
	if pack == null:
		return tier
	# Der Drucktext einer Essenz nennte die Seltenheit ein zweites Mal, mit anderem Wort.
	return "%s · %s\n%s" % [tier, PotPrize.KIND_NAMES[item["kind"]], PathText.essence_hover(pack.essence_id) if item["kind"] == PotPrize.ITEM_SOUL else Pack.info_body(pack)]

## Die Wirkung eines Stücks in einer Zeile.
static func item_effect(item: Dictionary) -> String:
	match String(item.get("kind", "")):
		PotPrize.ITEM_MONEY:
			return "Kommt beim Kassieren in deine Börse."
		PotPrize.ITEM_ENERGY:
			return "Lädt beim Kassieren deinen Speicher; was nicht hineinpaßt, verfällt."
		PotPrize.ITEM_POWERBANK:
			return "Dein Energie-Speicher wächst um %d." % GameRun.ENERGY_ROW
		PotPrize.ITEM_PROJECTOR:
			return "Ein weiterer Platz für einen Charm."
	var pack: Pack = item.get("pack")
	var net := Pack.net_line(pack) if pack != null else ""
	return net if net != "" else item_body(item).get_slice("\n", 1)

## „Modul, selten“.
static func piece_title(piece: Dictionary) -> String:
	return "%s, %s" % [PotPrize.KIND_NAMES[piece["kind"]], Pack.rarity_name(int(piece["tier"])).to_lower()]

# --- Hub: die Auskunft unter dem Zeiger ({line, hint, tone}, {} = nichts) ------------

static func peek_boss(state: Dictionary) -> Dictionary:
	var hub := hub_of(state)
	if hub.is_empty():
		return {}
	if run_won(state):
		return {"line": "Alle vier Bosse sind besiegt.", "hint": "Der Lauf ist gewonnen mit %s." % bits(int(hub["bits"])), "tone": TONE_GOOD}
	var length := int(hub["boss_length"])
	var open := maxi(0, length - int(hub["lamps"]))
	return {"line": "Der Boss hat %s, %s davon." % [lamps(length), "du hast %d" % int(hub["lamps"]) if int(hub["lamps"]) > 0 else "du hast noch keine"],
		"hint": "Die übrigen %d muß die Summe deiner %s Hände erreichen." % [open, count_word(int(state.get("hands_per_stage", stage_hands())))] if open > 1
			else ("Eine bleibt für deine Hände." if open == 1 else "Er fällt, sobald du ihm gegenüberstehst."),
		"tone": TONE_ASK if open > 0 else TONE_GOOD}

static func peek_register(state: Dictionary) -> Dictionary:
	var hub := hub_of(state)
	if hub.is_empty():
		return {}
	return {"line": "Register: %d von %d Bits." % [int(hub["register"]), int(hub["per_lamp"])], "tone": TONE_ASK,
		"hint": "Voll zündet es eine Lampe, die bei jedem Boss brennt. Jede Lampe einer abgerissenen Reihe ist ein Bit."}

static func peek_quarter(state: Dictionary, q: int) -> Dictionary:
	var plates: Array = state.get("quarters", [])
	if q < 0 or q >= plates.size():
		return {}
	var plate: Dictionary = plates[q]
	var number := int(plate["quarter"])
	var first := (number - 1) * Stage.PER_QUARTER + 1
	if String(plate["state"]) == "done":
		return {"line": "Viertel %d ist geschafft." % number, "hint": "Sein Boss hatte %s." % lamps(int(plate["boss"])), "tone": TONE_GOOD}
	return {"line": "Viertel %d: Reihen mit %s Lampen." % [number, _or_list(plate["widths"])],
		"hint": "Etappe %d und %d, dann der Boss mit %s. Breitere Reihen tragen mehr Beute." % [first, first + 1, lamps(int(plate["boss"]))],
		"tone": TONE_ASK if String(plate["state"]) == "now" else TONE_CALM}

static func _or_list(values: Array) -> String:
	var said: Array = values.map(func(value: int) -> String: return str(value))
	return said[0] if said.size() == 1 else "%s oder %s" % [", ".join(said.slice(0, -1)), said.back()]

static func peek_piece(piece: Dictionary) -> Dictionary:
	return {"line": piece_title(piece), "hint": "Gehört dir. Beim Kassieren zeigt sich, was genau es ist.", "tone": TONE_ASK}

## Die Hände der Etappe; rows sind ihre Zeilen (hand_row).
static func peek_hands(state: Dictionary) -> Dictionary:
	if not running(state):
		return {}
	var played: Array = state.get("hand_log", [])
	var table: Array = []
	var said: Array[String] = []
	for i in played.size():
		table.append(hand_row(i, played[i]))
		said.append(String(table[i][1]))
	return {"line": header(state), "tone": TONE_CALM, "rows": table,
		"hint": "Bisher: %s" % ", ".join(said) if not said.is_empty() else "Noch keine Hand gespielt."}

## Die Status-Zeile der Theke: „Boss in 2 Etappen: 20 von 32 Lampen“, "" = der Stand kennt keinen Hub.
static func shop_line(state: Dictionary) -> String:
	var hub := hub_of(state)
	if hub.is_empty() or run_won(state):
		return ""
	var away := int(state.get("to_boss", 0))
	return "%s: %d von %d Lampen" % ["Nächste Etappe: Boss" if away <= 1 else "Boss in %s" % stages(away), int(hub["lamps"]), int(hub["boss_length"])]

# --- Prestige (geparkt, Prestige.ENABLED) ---------------------------------------------

## Was der Lauf jetzt wert ist: {value, bonus („×2,5“, "" = keiner)}; {} = unbekannt.
static func prestige_card(state: Dictionary) -> Dictionary:
	var prestige: Dictionary = state.get("prestige", {}) if Prestige.ENABLED else {}
	if prestige.is_empty():
		return {}
	var bonus := Prestige.step_bonus(int(prestige["step"])) * Prestige.deal_bonus(int(prestige["deals"]))
	return {"value": BigNumber.short(float(prestige["worth"])), "bonus": BigNumber.factor(bonus, 2) if bonus > 1.0 else ""}

## Der Wert des Laufs unter dem Zeiger; vor dem ersten Boss zahlt Aufgeben nichts.
static func peek_prestige(state: Dictionary) -> Dictionary:
	var prestige: Dictionary = state.get("prestige", {}) if Prestige.ENABLED else {}
	if prestige.is_empty():
		return {}
	var hint := "Jede Lampe macht ihn mehr wert."
	if int(prestige["step"]) > 0:
		hint += " Darin: Stufe %s." % BigNumber.factor(Prestige.step_bonus(int(prestige["step"])))
	if float(prestige["now"]) <= 0.0:
		return {"line": "Aufgeben zahlt erst nach dem ersten Boss.", "tone": TONE_CALM, "hint": hint}
	return {"line": "Endet der Lauf jetzt: %s Prestige" % BigNumber.short(float(prestige["now"])), "tone": TONE_ASK, "hint": hint}

## Die MARKEN, die nach dem Lauf je eine Wahl bringen: [{level (Lampen im Hub), share (Weg von der vorigen hierher, 1 = erreicht)}].
static func choice_marks(state: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if (state.get("prestige", {}) as Dictionary).is_empty() or not Prestige.ENABLED:
		return out
	var before := 0
	var burning := int(hub_of(state).get("lamps", 0))
	for mark in RunChoices.MARKS:
		out.append({"level": mark, "share": clampf(float(burning - before) / float(mark - before), 0.0, 1.0)})
		before = mark
	return out

## Dieselben unter dem Zeiger: was schon verdient ist und wann die nächste kommt.
static func peek_choices(state: Dictionary) -> Dictionary:
	var marks := choice_marks(state)
	if marks.is_empty():
		return {}
	var open := marks.filter(func(mark: Dictionary) -> bool: return float(mark["share"]) < 1.0)
	var line := "Alle %d Wahlen verdient" % marks.size() if open.is_empty() else "Nächste Wahl ab %s" % lamps(int(open[0]["level"]))
	return {"line": line, "tone": TONE_GOOD if open.is_empty() else TONE_ASK,
		"hint": "Nach dem Lauf baut jede Wahl ein Ding dauerhaft aus. Wer vor dem ersten Boss aufgibt, bekommt keine."}

static func tone_color(tone: String) -> Color:
	match tone:
		TONE_ASK:
			return HubPainter.AMBER
		TONE_DANGER:
			return HubPainter.RED
		TONE_GOOD:
			return HubPainter.GREEN
	return HubPainter.INK
