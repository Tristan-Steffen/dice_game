class_name StageText
extends RefCounted
## Alle Texte der Etappe als reine Funktion von GameRun.stage_state() und der Vorschau eines Balkens.
## Vorschau = preview_assign(), dazu {free (Punkte ohne Regeln), broken (ids), hidden (Zahl der Würfel, die dort nicht
## zählen), facts (GameRun.hand_facts), key (gewertete Kombination)}.

const TONE_CALM := "calm"
const TONE_ASK := "ask"
const TONE_DANGER := "danger"
const TONE_GOOD := "good"

const LOST_WORD := "LAUF VERLOREN"
const GOAL_WORD := "BOSS GESCHAFFT"
const ASK_BAR := "Klick auf den Balken, der sie bekommt"
const WORTHLESS := "Zählt an diesem Balken nicht"
const COUNT_WORDS: Array[String] = ["kein", "ein", "zwei", "drei", "vier", "fünf", "sechs"]
const BAR_NAMES: Array[String] = ["Menge", "Mitte", "Seltenheit"]

## Der Teil, den StageBarsView.part_at für die Regel-Marke der Mitte meldet; darunter zählen die Abschnitte.
const PART_RULE := 100

## Kurzform einer Regel; {v} ist ihr Wert. Für 0 und 1 Neuwurf und die eine Kombination SHORT_AT.
const SHORT := {
	BarRule.FLAT: "kein Auge über {v}", BarRule.STEEP: "kein Auge unter {v}",
	BarRule.TILTED_FLOOR: "nur ungerade", BarRule.BALANCED_SCALES: "nur gerade",
	BarRule.NARROW: "höchstens {v} Würfel", BarRule.FULL_COUNT: "mindestens {v} Würfel",
	BarRule.REGULAR: "ohne deine Top {v}", BarRule.ALL_ROUNDER: "jede Kombination 1×",
	BarRule.STANDARD_PROTOCOL: "nur eine Kombination", BarRule.SWIFT: "höchstens {v} Neuwürfe",
	BarRule.DARING: "mindestens {v} Neuwürfe", BarRule.FRESH: "nur der 1. Einsatz", BarRule.ROTATION: "jeder Block 1×",
}
const SHORT_AT := {
	"swift0": "kein Neuwurf", "swift1": "höchstens 1 Neuwurf", "daring1": "mindestens 1 Neuwurf",
	"regular1": "ohne deine Lieblingshand",
}

static func points(value: float) -> String:
	if value >= 1000000.0:
		return BigNumber.short(value)
	return BigNumber.grouped(int(ceilf(value - 0.001)))

static func points_words(value: float) -> String:
	return "1 Punkt" if is_equal_approx(value, 1.0) else "%s Punkte" % points(value)

static func hands(count: int) -> String:
	return "1 Hand" if count == 1 else "%d Hände" % count

static func stages(count: int) -> String:
	return "1 Etappe" if count == 1 else "%d Etappen" % count

static func pieces(count: int) -> String:
	return "1 Stück" if count == 1 else "%s Stücke" % BigNumber.grouped(count)

static func percent(share: float) -> String:
	return "%d %%" % roundi(share * 100.0)

static func count_word(count: int) -> String:
	return COUNT_WORDS[count] if count >= 0 and count < COUNT_WORDS.size() else str(count)

static func capital(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)

static func times(count: int) -> String:
	return ["nie", "einmal", "zweimal", "dreimal"][count] if count <= 3 else "%dmal" % count

## Die Hände einer ganzen Etappe.
static func stage_hands() -> int:
	return GameRun.BLOCK_COUNT * GameRun.USES_PER_BLOCK

static func running(state: Dictionary) -> bool:
	return String(state.get("phase", "")) == "running"

## Die Hände im Kopf des Hubs: [Zahl, Wort, Ton], [] = es läuft keine Etappe. Mit Vorschau stehen sie auf dem Stand
## NACH der Hand.
static func hands_figure(state: Dictionary, preview := {}) -> Array:
	if not running(state):
		return []
	var left := int((preview.get("state", state) as Dictionary).get("hands_left", 0))
	return [str(left), "Hand" if left == 1 else "Hände",
		TONE_DANGER if left <= 2 and boss_target(state) > 0 and not boss_beaten(state) else (TONE_CALM if preview.is_empty() else TONE_ASK)]

## „Akt 1 · Etappe 2 von 9“, beim Boss „BOSS · Etappe 3 von 9“.
static func header(state: Dictionary) -> String:
	var number := int(state.get("number", 1))
	var count := int(state.get("count", GameRun.STAGE_COUNT))
	var over := number > count
	var lead := "BOSS" if Stage.is_boss(number) else ("Endlos" if over else "Akt %d" % Stage.act_of(number))
	return "%s · Etappe %d" % [lead, number] + ("" if over else " von %d" % count)

static func bar_of(state: Dictionary, i: int) -> Dictionary:
	var bars: Array = state.get("bars", [])
	return bars[i] if i >= 0 and i < bars.size() else {}

## „Menge“, „Mitte“, „Seltenheit“.
static func bar_name(i: int) -> String:
	return BAR_NAMES[i]

## Der Titel über dem Balken; die Mitte nennt ihr Level, beim Boss samt seinem.
static func bar_title(state: Dictionary, i: int) -> String:
	if i != Stage.CENTER:
		return BAR_NAMES[i].to_upper()
	return level_text(state).to_upper()

static func level_of(state: Dictionary) -> int:
	return int(bar_of(state, Stage.CENTER).get("runs", 0))

## Das Level, das der Boss DIESER Etappe verlangt (0 = sie ist frei). Die Regel liegt noch auf dem gezeigten Balken,
## wenn der Sieg schon gebucht ist.
static func boss_target(state: Dictionary) -> int:
	var fights := bool((state.get("boss", {}) as Dictionary).get("active", false)) \
		or not (bar_of(state, Stage.CENTER).get("rules", []) as Array).is_empty()
	return Stage.target_of(int(state.get("number", 1))) if fights else 0

## Hat die Mitte erreicht, was der Boss dieser Etappe verlangt?
static func boss_beaten(state: Dictionary) -> bool:
	return boss_target(state) > 0 and level_of(state) >= boss_target(state)

static func level_text(state: Dictionary) -> String:
	var target := boss_target(state)
	return "Level %d" % level_of(state) + (" / %d" % target if target > 0 else "")

## Stücke, die die Menge jedem offenen Abschnitt der sichtbaren Mitte dazulegt; der letzte ist immer offen.
static func amount_bonus(state: Dictionary) -> int:
	var kinds: Array = bar_of(state, Stage.CENTER).get("kinds", [])
	return int((kinds.back() as Dictionary).get("bonus", 0)) if not kinds.is_empty() else 0

## Das Level eines Seitenbalkens: so oft war er schon voll.
static func side_level(state: Dictionary, i: int) -> String:
	return "Level %d" % int(bar_of(state, i).get("runs", 0))

## Um welchen Faktor der nächste Durchgang teurer wird als der sichtbare.
static func growth_text(state: Dictionary, i: int) -> String:
	return "Kosten ×%s" % BigNumber.decimal(Stage.growth_of(i, int(bar_of(state, i).get("runs", 0))), 2)

## Was der Seitenbalken i gibt, wenn er voll ist; vorher steigt nichts.
static func full_text(state: Dictionary, i: int) -> String:
	if i == Stage.AMOUNT:
		return "Voll: +1 Stück je offenem Abschnitt"
	return "Voll: %s ab ungewöhnlich" % percent(Stage.rise_at(int(bar_of(state, i).get("runs", 0)) + 1))

# --- Regeln ------------------------------------------------------------------------

static func rule_short(rule: Dictionary) -> String:
	var value := int(rule.get("value", 0))
	var id := String(rule["id"])
	return String(SHORT_AT.get("%s%d" % [id, value], SHORT.get(id, ""))).format({"v": value})

## Die Marke am Balken: das Bild daneben nennt die Gruppe, darum ohne deren Wort.
static func rule_mark(rule: Dictionary) -> String:
	var text := String(rule["mark"])
	for word: String in [" Würfel", " Neuwürfe", " Neuwurf"]:
		text = text.trim_suffix(word)
	return text

## Um wie viel die Hand eine Bedingung verfehlt, in Worten.
static func why_broken(rule: Dictionary, facts: Dictionary) -> String:
	var value := int(rule.get("value", 0))
	match String(rule["id"]):
		BarRule.NARROW:
			return "%d Würfel sind %s zu viel" % [int(facts.get("dice", 0)), _one(int(facts.get("dice", 0)) - value)]
		BarRule.FULL_COUNT:
			return "%d Würfel sind %s zu wenig" % [int(facts.get("dice", 0)), _one(value - int(facts.get("dice", 0)))]
		BarRule.SWIFT:
			return "%s Neuwurf zu viel" % _one(int(facts.get("rerolls", 0)) - value) if int(facts.get("rerolls", 0)) - value == 1 \
				else "%s Neuwürfe zu viel" % count_word(int(facts.get("rerolls", 0)) - value)
		BarRule.DARING:
			return "%s Neuwurf zu wenig" % _one(value - int(facts.get("rerolls", 0))) if value - int(facts.get("rerolls", 0)) == 1 \
				else "%s Neuwürfe zu wenig" % count_word(value - int(facts.get("rerolls", 0)))
		BarRule.FRESH:
			return "nur der erste Einsatz zählt"
		BarRule.ROTATION:
			return "dieser Block war schon hier"
	return rule_short(rule)

static func _one(count: int) -> String:
	return "einer" if count == 1 else count_word(count)

static func broken_rule(bar: Dictionary, preview: Dictionary) -> Dictionary:
	var broken: Array = preview.get("broken", [])
	for rule: Dictionary in bar.get("rules", []):
		if String(rule["id"]) in broken:
			return rule
	return {}

# --- Stücke ------------------------------------------------------------------------

static func piece_label(piece: Dictionary) -> String:
	return String(piece.get("label", ""))

## Art und Zahl eines Abschnitts der Mitte, samt den Stücken aus der Menge.
static func kind_text(slot: Dictionary) -> String:
	var text := String(PotPrize.KIND_NAMES[slot["kind"]])
	return text if int(slot["count"]) <= 1 else "%d× %s" % [int(slot["count"]), text]

## Was ein Stück tut, für die Auskunft der Grube.
static func item_body(item: Dictionary) -> String:
	var tier := Pack.rarity_name(int(item.get("tier", 0))).capitalize()
	match String(item.get("kind", "")):
		PotPrize.ITEM_PART:
			return "%s · Modul\n%s" % [tier, (item["part"] as ComboPart).description]
		PotPrize.ITEM_CHARM:
			return "%s · Charm\n%s" % [tier, (item["charm"] as Charm).description]
		PotPrize.ITEM_MONEY, PotPrize.ITEM_ENERGY, PotPrize.ITEM_POWERBANK, PotPrize.ITEM_PROJECTOR:
			return "%s · %s\n%s" % [tier, PotPrize.KIND_NAMES[item["kind"]], item_effect(item)]
	var pack: Pack = item.get("pack")
	if pack == null:
		return tier
	# Der Drucktext einer Essenz nennte die Seltenheit ein zweites Mal, mit anderem Wort.
	return "%s · %s\n%s" % [tier, PotPrize.KIND_NAMES[item["kind"]], pack.description if item["kind"] == PotPrize.ITEM_SOUL else Pack.info_body(pack)]

## Die Wirkung eines Stücks in einer Zeile.
static func item_effect(item: Dictionary) -> String:
	match String(item.get("kind", "")):
		PotPrize.ITEM_MONEY:
			return "Gehört dir, wenn die Etappe gewonnen ist."
		PotPrize.ITEM_ENERGY:
			return "Lädt deinen Speicher, wenn die Etappe gewonnen ist; was nicht hineinpaßt, verfällt."
		PotPrize.ITEM_POWERBANK:
			return "Dein Energie-Speicher wächst um %d." % GameRun.ENERGY_ROW
		PotPrize.ITEM_PROJECTOR:
			return "Ein weiterer Platz für einen Charm."
	var pack: Pack = item.get("pack")
	var net := Pack.net_line(pack) if pack != null else ""
	return net if net != "" else item_body(item).get_slice("\n", 1)

# --- Urteil ------------------------------------------------------------------------

## Mit dem Stand nennt der Grund beide Level.
static func lost_text(reason: String, state := {}) -> String:
	if reason != Stage.LOST_NO_GOAL:
		return ""
	if boss_target(state) <= 0:
		return "Das Level des Bosses ist nicht erreicht."
	return "Der Boss verlangte Level %d, erreicht ist Level %d." % [boss_target(state), level_of(state)]

static func loses(preview: Dictionary) -> bool:
	return String(preview.get("lost_reason", "")) != ""

static func hand_points(preview: Dictionary) -> float:
	return float((preview.get("receipt", {}) as Dictionary).get("points", 0.0))

## Urlader: der Mult, den er aus dieser Hand speichert (0 = er tut es nicht).
static func boot_mult(preview: Dictionary) -> float:
	return float((preview.get("facts", {}) as Dictionary).get("boot_mult", 0.0))

static func boot_text(preview: Dictionary) -> String:
	return "der Urlader speichert +%s Mult" % ScoreBreakdown.format_add(boot_mult(preview))

## Rot malt, was nichts bringt oder den Lauf kostet.
static func bad(preview: Dictionary) -> bool:
	return not preview.is_empty() and (loses(preview) or (hand_points(preview) <= 0.0 and boot_mult(preview) <= 0.0))

## „270 Punkte“, unter einer Regel „105 statt 270“.
static func value_text(preview: Dictionary) -> String:
	var value := hand_points(preview)
	var free := float(preview.get("free", value))
	return "%s statt %s" % [points(value), points(free)] if value < free - 0.5 else points_words(value)

## Was die Hand am Balken i auslöst ("" = nur Punkte). Ein Seitenbalken gibt erst etwas, wenn er voll ist.
static func gain_text(state: Dictionary, i: int, preview: Dictionary) -> String:
	var receipt: Dictionary = preview["receipt"]
	var completed := bool(receipt.get("completed", false))
	match i:
		Stage.AMOUNT:
			var raised := int(receipt.get("raised", 0))
			return "" if not completed else "%s, +%s an %s" % [_full_word(receipt), pieces(passes(receipt)),
				"1 Abschnitt" if raised == 1 else "%d Abschnitten" % raised]
		Stage.RARITY:
			return "%s, %s → %s" % [_full_word(receipt), percent(float(state["rise_chance"])), percent(float(receipt["rise_chance"]))] if completed else ""
	var loot := int(receipt.get("loot_count", 0))
	if bool(receipt.get("secures", false)):
		return "Boss geschafft, " + pieces(loot)
	if completed:
		return "+%d Level, %s" % [int(receipt["level_after"]) - int(receipt["level_before"]), pieces(loot)]
	return pieces(loot) if loot > 0 else ""

## Volle Durchgänge dieses Belegs.
static func passes(receipt: Dictionary) -> int:
	return int(receipt["level_after"]) - int(receipt["level_before"])

static func _full_word(receipt: Dictionary) -> String:
	return "voll" if passes(receipt) <= 1 else "%d× voll" % passes(receipt)

## Was Charms an andere Balken weiterleiten, als Satz ("" = nichts).
static func flow_text(preview: Dictionary) -> String:
	var said: Array[String] = []
	for receipt: Dictionary in preview.get("flows", []):
		said.append("%s an %s" % [points(float(receipt["points"])), BAR_NAMES[int(receipt["bar"])]])
	return "Dazu %s." % ", ".join(said) if not said.is_empty() else ""

## Was dem gezeigten Balken nach der Hand noch fehlt.
static func left_text(state: Dictionary, i: int, preview: Dictionary) -> String:
	var short := float(bar_of(state, i)["goal"]) - float(preview["receipt"]["after"])
	return "noch %s bis %s" % [points(short), "Level %d" % (level_of(state) + 1) if i == Stage.CENTER else "voll"]

## Warum die Hand hier weniger zählt ("" = sie zählt ganz).
static func rule_text(bar: Dictionary, preview: Dictionary) -> String:
	var rule := broken_rule(bar, preview)
	if not rule.is_empty():
		return why_broken(rule, preview.get("facts", {}))
	var value := hand_points(preview)
	if value >= float(preview.get("free", value)) - 0.5:
		return ""
	if value <= 0.0:
		return "keine erlaubte Kombination"
	var hidden := int(preview.get("hidden", 0))
	if hidden > 0:
		return "%s Würfel %s nicht" % [count_word(hidden), "zählt" if hidden == 1 else "zählen"]
	return "zählt nur als %s" % DiceScoring.label_for(String(preview["key"])) if String(preview.get("key", "")) != "" else ""

## Die Zeile eines Balkens: [Text, Ton]. Mit Vorschau sagt sie, was die Hand hier wert ist, sonst nichts.
static func bar_foot(state: Dictionary, i: int, preview := {}) -> Array:
	var bar := bar_of(state, i)
	if not preview.is_empty():
		var why := rule_text(bar, preview)
		if boot_mult(preview) > 0.0 and not loses(preview):
			return ["%s: %s" % [value_text(preview), boot_text(preview)], TONE_ASK]
		if hand_points(preview) <= 0.0:
			return ["%s: %s" % [value_text(preview), why if why != "" else WORTHLESS.to_lower()], TONE_DANGER]
		if loses(preview):
			return ["%s: %s" % [value_text(preview), LOST_WORD], TONE_DANGER]
		var said: Array[String] = []
		for part: String in [gain_text(state, i, preview), why]:
			if part != "":
				said.append(part)
		if not bool(preview["receipt"].get("completed", false)) and why == "":
			said.append(left_text(state, i, preview))
		return ["%s: %s" % [value_text(preview), ", ".join(said)], TONE_ASK]
	return ["", TONE_CALM]

# --- Grube -------------------------------------------------------------------------

static func pit_number(value: float) -> String:
	return "1 PUNKT" if is_equal_approx(value, 1.0) else "%s PUNKTE" % points(value)

## Die Gruben-Karte der Balken-Wahl; mit Vorschau steht der Wert am Balken unter dem Zeiger.
static func pit_card(state: Dictionary, i := -1, preview := {}) -> Dictionary:
	if preview.is_empty():
		return {"question": ASK_BAR, "tone": TONE_ASK}
	if boot_mult(preview) > 0.0:
		return {"question": ASK_BAR, "tone": TONE_ASK}
	if hand_points(preview) <= 0.0:
		return {"question": capital(rule_text(bar_of(state, i), preview)), "tone": TONE_DANGER}
	return {"question": ASK_BAR, "tone": TONE_DANGER if bad(preview) else TONE_ASK}

## Die Hand wertet an diesem Balken nicht: 0 Punkte.
static func worthless_card() -> Dictionary:
	return {"headline": pit_number(0.0), "question": WORTHLESS, "tone": TONE_DANGER}

## Die Rückfrage vor dem Beenden, solange Hände übrig sind ({} = sofort beenden).
static func finish_card(state: Dictionary) -> Dictionary:
	var left := int(state.get("hands_left", 0))
	if not bool(state.get("can_finish", false)) or left <= 0:
		return {}
	return {"headline": "ETAPPE BEENDEN?", "tone": TONE_ASK, "question": "%s: +%d Energie" % [
		"1 Hand bleibt" if left == 1 else "%d Hände bleiben" % left, int(state.get("finish_energy", left))]}

## Der Kopf der Auszahlung aus GameRun.last_win; ungespielte Hände stehen in einer zweiten Zeile.
static func win_text(win: Dictionary) -> String:
	if win.is_empty():
		return ""
	var number := int(win["number"])
	var out := "%s · Level %d" % ["Boss %d besiegt" % Stage.act_of(number) if bool(win["boss"]) else "Etappe %d" % number, int(win["level"])]
	if int(win["levels"]) > 0:
		out += " · +%d in dieser Etappe" % int(win["levels"])
	var spare := int(win["hands"])
	if spare > 0:
		out += "\n%s ungespielt: +%d Energie" % [hands(spare), int(win["energy"])]
		if int(win["energy"]) < spare:
			out += ", der Speicher ist voll"
	return out

# --- Hub ---------------------------------------------------------------------------

## Die Auskunft unter dem Zeiger ohne liegende Hand: {line, hint, tone}, {} = nichts. held: Stücke, die gebucht, aber
## noch nicht enthüllt sind; ihr Abschnitt nennt weiter nur die Art.
static func peek(state: Dictionary, i: int, part: int, held: Array = []) -> Dictionary:
	var bar := bar_of(state, i)
	if bar.is_empty() or part < 0:
		return {}
	if part >= PART_RULE:
		var rules: Array = bar["rules"]
		return peek_rule(rules[0]) if not rules.is_empty() else {}
	match i:
		Stage.AMOUNT:
			var bonus := amount_bonus(state)
			return {"line": full_text(state, i) + ".", "tone": TONE_ASK,
				"hint": "Gilt für die sichtbare Mitte, bis sie voll ist." if bonus == 0 \
					else "Jetzt +%d, bis die Mitte voll ist." % bonus}
		Stage.RARITY:
			return {"line": full_text(state, i) + ".", "tone": TONE_ASK,
				"hint": "Jetzt wird ein neues Stück mit %s ungewöhnlich oder besser." % percent(float(state["rise_chance"]))}
	var kinds: Array = bar["kinds"]
	return _peek_section(kinds[part], part, held) if part < kinds.size() and not (kinds[part] as Dictionary).is_empty() else {}

static func _peek_section(slot: Dictionary, k: int, held: Array) -> Dictionary:
	var earned: Array = slot["earned"]
	if earned.is_empty() or earned.any(func(piece: Dictionary) -> bool: return piece["item"] in held):
		var hint := "Was genau und wie selten, zeigt sich in der Grube."
		if bool(slot["big"]):
			hint = "Jedes für sich gewürfelt und mindestens selten."
		if int(slot["bonus"]) > 0:
			hint = "%d davon %s aus der Menge. " % [int(slot["bonus"]), "kommt" if int(slot["bonus"]) == 1 else "kommen"] + hint
		return {"line": "Abschnitt %d: %s" % [k + 1, kind_text(slot)], "tone": TONE_ASK, "hint": hint}
	var said := piece_list(earned)
	if earned.all(func(piece: Dictionary) -> bool: return bool(piece["home"])):
		return {"line": said, "tone": TONE_CALM, "hint": "Schon genommen, in einer früheren Etappe."}
	var lost := earned.filter(func(piece: Dictionary) -> bool: return bool(piece["shattered"]))
	if lost.size() == earned.size():
		return {"line": "%s: verloren." % said, "hint": "Ein Fumble nahm es aus der Grube.", "tone": TONE_DANGER}
	var out := {"line": said, "tone": TONE_ASK, "hint": item_effect(earned[0]["item"])}
	if not lost.is_empty():
		out["hint"] = "Verloren durch einen Fumble: %s." % piece_list(lost)
	return out

## Die Namen der Stücke; ab dem vierten nur noch ihre Zahl.
static func piece_list(earned: Array) -> String:
	var names: Array = earned.slice(0, 3).map(piece_label)
	return ", ".join(names) + (" und %d mehr" % (earned.size() - 3) if earned.size() > 3 else "")

static func peek_rule(rule: Dictionary) -> Dictionary:
	var locked := locked_text(rule)
	return {"line": "%s: %s" % [rule["name"], rule_short(rule)], "tone": TONE_ASK,
		"hint": String(rule["text"]) + ("" if locked == "" else " " + locked)}

## „Gesperrt: Paar, Drilling.“; mehr als drei nennt sie nicht ("").
static func locked_text(rule: Dictionary) -> String:
	var combos: Array = rule.get("combos", [])
	if combos.is_empty() or combos.size() > 3:
		return ""
	return "Gesperrt: %s." % ", ".join(combos.map(func(key: String) -> String: return DiceScoring.label_for(key)))

## Der laufende, sonst der nächste Boss: {goal („4/10“, mit Vorschau NACH der Hand), group, rule (Kurzform), tone};
## {} = es gibt keinen.
static func boss_card(state: Dictionary, preview := {}) -> Dictionary:
	var boss: Dictionary = state.get("boss", {})
	if boss.is_empty():
		return {}
	var rule: Dictionary = boss["rule"]
	var level := level_of(preview.get("state", state))
	var tone := TONE_CALM
	if bool(boss["active"]):
		tone = TONE_GOOD if level >= int(boss["target"]) else TONE_ASK
	return {"goal": "%d/%d" % [level, int(boss["target"])], "group": rule.get("group", ""),
		"rule": capital(rule_short(rule)) if not rule.is_empty() else "", "tone": tone}

## Der Boss unter dem Zeiger: was er verlangt und seine Regel als ganzer Satz.
static func peek_boss(state: Dictionary) -> Dictionary:
	var boss: Dictionary = state.get("boss", {})
	if boss.is_empty():
		return {}
	var rule: Dictionary = boss["rule"]
	var out := {"line": "Etappe %d verlangt Level %d, sonst verloren." % [int(boss["number"]), int(boss["target"])],
		"hint": "", "tone": TONE_ASK}
	if not rule.is_empty():
		var locked := locked_text(rule)
		out["hint"] = "%s: %s" % [rule["name"], rule["text"]] + ("" if locked == "" else " " + locked)
	var need := float(state.get("points_needed", 0.0))
	if need > 0.0:
		out["hint"] = ("Noch %s. " % points_words(need) + String(out["hint"])).strip_edges()
	return out

## Der Preis des Fumbles unter dem Zeiger. cost: RerollPanelView.fumble_line.
static func peek_fumble(cost: String) -> Dictionary:
	return {"line": "Fumble: %s" % (cost if cost != "" else "nur die Hand"), "tone": TONE_DANGER if cost != "" else TONE_CALM,
		"hint": "Er kommt, wenn der Neuwurf nichts verbessert."}

## Was die Hand am Balken i dort bringt: {line, hint, tone}, {} = es zeigt keine.
static func hand_lines(state: Dictionary, preview: Dictionary, i: int) -> Dictionary:
	if preview.is_empty() or i < 0:
		return {}
	var bar := bar_of(state, i)
	var receipt: Dictionary = preview["receipt"]
	var out := {"line": "%s: %s" % [bar_name(i), points_words(hand_points(preview))],
		"tone": TONE_DANGER if bad(preview) else TONE_ASK}
	var broken := broken_rule(bar, preview)
	if loses(preview):
		out["hint"] = "Damit ist der Lauf verloren. " + lost_text(String(preview["lost_reason"]), preview.get("state", state))
	elif not broken.is_empty():
		out["hint"] = String(broken["text"])
	elif boot_mult(preview) > 0.0:
		out["hint"] = "Keine Punkte: %s für jede weitere Hand der Etappe." % boot_text(preview)
	elif hand_points(preview) <= 0.0:
		out["hint"] = "Unter der Regel des Bosses bleibt keine Kombination."
	elif bool(receipt.get("completed", false)):
		out["hint"] = _full_hint(state, i, receipt)
	else:
		var why := rule_text(bar, preview)
		var key := String(preview.get("key", ""))
		if int(preview.get("hidden", 0)) > 0 and why != "" and key != "":
			why += ", es bleibt %s" % DiceScoring.label_for(key)
		out["hint"] = (capital(why) + "." if why != "" else "Er steht dann bei %s von %s." % [
			points(float(receipt.get("after", 0.0))), points(float(bar["goal"]))])
	var flows := flow_text(preview)
	if flows != "" and not loses(preview):
		out["hint"] += " " + flows
	return out

## Was ein voller Balken i auslöst, als ganzer Satz.
static func _full_hint(state: Dictionary, i: int, receipt: Dictionary) -> String:
	if i == Stage.CENTER:
		var text := "Level %d → %d, %s Beute." % [int(receipt["level_before"]), int(receipt["level_after"]), pieces(int(receipt["loot_count"]))]
		if bool(receipt.get("secures", false)):
			text += " Der Boss ist geschafft%s." % (", die Etappe gewonnen" if bool(receipt.get("won", false)) else "")
		return text
	var raised := int(receipt.get("raised", 0))
	var full := capital(_full_word(receipt))
	var said := "%s: %s mehr an %s." % [full, pieces(passes(receipt)),
		"1 offenen Abschnitt" if raised == 1 else "%d offenen Abschnitten" % raised] if i == Stage.AMOUNT \
		else "%s: Aufstieg %s → %s." % [full, percent(float(state["rise_chance"])), percent(float(receipt["rise_chance"]))]
	var wasted := float(receipt.get("wasted", 0.0))
	return said + (" %s verfallen." % points_words(wasted) if wasted >= 1.0 else "")

## Die HANDLEISTE: {hands (jede verbrauchte Hand: {points, fumble}), ghost (Punkte der gezeigten Hand, −1 = keine), left (Hände,
## die danach bleiben), need (was jede Hand bis zum Boss bringen muß, mit Vorschau NACH der Hand), need_text, average, tone}.
## Nach dem Sieg steht noch die gewonnene Etappe. Alarm schlägt der Schnitt nur, wenn der Boss läuft.
static func log_card(state: Dictionary, preview := {}) -> Dictionary:
	var shown: Dictionary = preview.get("state", state)
	var average := float(state.get("average_hand", 0.0))
	var fights := bool((state.get("boss", {}) as Dictionary).get("active", false))
	var tone: String = {GameRun.MARGIN_SHORT: TONE_DANGER, GameRun.MARGIN_TIGHT: TONE_ASK,
		GameRun.MARGIN_GOOD: TONE_GOOD}.get(String(shown.get("margin", "")) if fights else "", TONE_CALM)
	var beaten := float(shown.get("points_needed", 0.0)) <= 0.0
	var need := 0.0 if beaten else float(shown.get("needed_per_hand", 0.0))
	return {"hands": state.get("hand_log", []), "ghost": hand_points(preview) if not preview.is_empty() else -1.0,
		"left": int(shown.get("hands_left", 0)) if running(state) else 0, "need": need,
		"need_text": "Level erreicht" if beaten else "%s nötig je Hand" % points(need),
		"average": "Schnitt %s" % points(average) if average > 0.0 else "", "tone": tone}

## Das Feld unten: in der Etappe die Beute in der Grube und der Preis des Fumbles, sonst die Blöcke, die noch eine
## Prägung annehmen: {title, side, side_tone, pieces: [{kind, tier}], more (weitere Stücke), blocks: [bool]}.
const STAKE_PIECES := 8
static func stake_card(state: Dictionary, loot: Array, fumble := "") -> Dictionary:
	var out := {"title": "Beute", "side": "", "side_tone": TONE_DANGER, "pieces": [], "more": 0, "blocks": []}
	if not running(state):
		var free := int(state.get("presses_left", 0))
		out.merge({"title": "Prägen", "side": "%d frei" % free if free > 0 else "fertig",
			"side_tone": TONE_ASK if free > 0 else TONE_CALM, "blocks": state.get("pressable", [])}, true)
		return out
	if fumble != "" and not loot.is_empty():
		out["side"] = "Fumble: %s" % fumble
	var fits := loot.size() if loot.size() <= STAKE_PIECES else STAKE_PIECES - 1
	for item: Dictionary in loot.slice(0, fits):
		out["pieces"].append({"kind": String(item["kind"]), "tier": int(item["tier"])})
	out["more"] = loot.size() - fits
	return out

## Wie weit die Mitte auf dem Weg zum Level des Bosses ist (0 bis 1), jetzt und nach der gezeigten Hand.
static func progress(state: Dictionary, preview := {}) -> Dictionary:
	var target := maxi(1, int((state.get("boss", {}) as Dictionary).get("target", 1)))
	var now := _reach(state, target)
	return {"now": now, "after": maxf(now, _reach(preview.get("state", state), target)), "target": target}

static func _reach(state: Dictionary, target: int) -> float:
	var bar := bar_of(state, Stage.CENTER)
	if bar.is_empty():
		return 0.0
	return clampf((float(level_of(state)) + clampf(float(bar["points"]) / maxf(1.0, float(bar["goal"])), 0.0, 1.0)) / float(target), 0.0, 1.0)

## Der Weg: {now (die Etappen des laufenden Akts), run (alle des Laufs, endlos die laufenden neun)}, jede Etappe {number,
## boss, target (Level des Bosses), state ("done", "now", "ahead")}. Nach einem besiegten Boss läuft schon der nächste Akt.
static func path(state: Dictionary) -> Dictionary:
	var number := maxi(1, int(state.get("number", 1)))
	var won := String(state.get("phase", "")) == "won"
	var act := Stage.act_of(int((state.get("boss", {}) as Dictionary).get("number", number)))
	var acts := GameRun.STAGE_COUNT / Stage.STAGES_PER_ACT
	var first := (act - 1) / acts * acts + 1
	var all: Array[Dictionary] = []
	for each in range(first, first + acts):
		all.append_array(_act_stops(each, number, won))
	return {"now": _act_stops(act, number, won), "run": all}

static func _act_stops(act: int, number: int, won: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for n in range((act - 1) * Stage.STAGES_PER_ACT + 1, act * Stage.STAGES_PER_ACT + 1):
		out.append({"number": n, "boss": Stage.is_boss(n), "target": Stage.target_of(n),
			"state": "done" if n < number or (n == number and won) else ("now" if n == number else "ahead")})
	return out

static func tone_color(tone: String) -> Color:
	match tone:
		TONE_ASK:
			return StageBarsView.GOLD
		TONE_DANGER:
			return StageBarsView.RED
		TONE_GOOD:
			return StageBarsView.GREEN
	return StageBarsView.INK
