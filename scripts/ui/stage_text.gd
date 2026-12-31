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
const GOAL_WORD := "VIERTEL GESCHAFFT"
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

## Ist die Zugabe die nächste oder laufende Hand?
static func encore_open(state: Dictionary) -> bool:
	return String(state.get("encore", "")) == GameRun.ENCORE_OPEN

## Die Hände im Kopf des Hubs: [Zahl, Wort, Ton], [] = es läuft keine Etappe. Mit Vorschau stehen sie auf dem Stand
## NACH der Hand.
static func hands_figure(state: Dictionary, preview := {}) -> Array:
	if not running(state):
		return []
	var shown: Dictionary = preview.get("state", state)
	var left := int(shown.get("hands_left", 0))
	return [str(left), "Zugabe" if encore_open(shown) else ("Hand" if left == 1 else "Hände"),
		TONE_DANGER if left <= 2 and goal_target(state) > 0 and not goal_reached(state) else (TONE_CALM if preview.is_empty() else TONE_ASK)]

## „Etappe 2“, „Ziel-Etappe 3“.
static func header(state: Dictionary) -> String:
	var number := int(state.get("number", 1))
	return "%s %d" % ["Ziel-Etappe" if Stage.is_goal_stage(number) else "Etappe", number]

static func bar_of(state: Dictionary, i: int) -> Dictionary:
	var bars: Array = state.get("bars", [])
	return bars[i] if i >= 0 and i < bars.size() else {}

## „Menge“, „Mitte“, „Seltenheit“.
static func bar_name(i: int) -> String:
	return BAR_NAMES[i]

## Der Titel über dem Balken; die Mitte nennt ihr Level im Viertel und das verlangte.
static func bar_title(state: Dictionary, i: int) -> String:
	if i != Stage.CENTER:
		return BAR_NAMES[i].to_upper()
	return level_text(state).to_upper()

## Das Level im VIERTEL.
static func level_of(state: Dictionary) -> int:
	return int(state.get("level", run_level_of(state) - int(goal_of(state).get("base", 0))))

## Das Level des LAUFS.
static func run_level_of(state: Dictionary) -> int:
	var run: Dictionary = goal_of(state).get("run", {})
	return int(run.get("level", bar_of(state, Stage.CENTER).get("runs", 0)))

static func goal_of(state: Dictionary) -> Dictionary:
	return state.get("goal", {})

## Die eigene Pflicht des Viertels, ohne das, was dem Lauf fehlt.
static func duty_of(goal: Dictionary) -> int:
	return int(goal.get("due", Stage.LEVELS_PER_GOAL))

static func quarter_of(state: Dictionary) -> int:
	return int(goal_of(state).get("quarter", Stage.goal_index(int(state.get("number", 1)))))

## Das letzte Viertel ist geschafft, der Lauf zu Ende.
static func run_won(state: Dictionary) -> bool:
	var row := quarters(state)
	return not row.is_empty() and row.back()["state"] == "done"

## Das Level, das DIESE Etappe verlangt (0 = sie ist frei oder schon gewonnen).
static func goal_target(state: Dictionary) -> int:
	return int(goal_of(state)["target"]) if bool(goal_of(state).get("active", false)) else 0

## Hat die Mitte erreicht, was diese Ziel-Etappe verlangt? Nach ihrem Sieg gilt es bis zum Wechsel des Viertels.
static func goal_reached(state: Dictionary) -> bool:
	return goal_target(state) > 0 and level_of(state) >= goal_target(state)

static func level_text(state: Dictionary) -> String:
	var target := int(goal_of(state).get("target", 0))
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
	return "Kosten ×%s" % BigNumber.decimal(Stage.growth_of(i, int(bar_of(state, i).get("runs", 0)), quarter_of(state)), 2)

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

## Mit dem Stand nennt der Grund beide Level. Wer die Pflicht des letzten Viertels hat, dem fehlte nur das Laufziel.
static func lost_text(reason: String, state := {}) -> String:
	if reason != Stage.LOST_NO_GOAL:
		return ""
	if goal_target(state) <= 0:
		return "Das Viertelziel ist nicht erreicht."
	var run: Dictionary = goal_of(state).get("run", {})
	if quarter_of(state) >= Stage.QUARTERS and level_of(state) >= duty_of(goal_of(state)) and int(run.get("left", 0)) > 0:
		return "Dem Lauf %s %d Level: %d von %d." % ["fehlt" if int(run["left"]) == 1 else "fehlen", int(run["left"]), int(run["level"]), int(run["goal"])]
	return "Viertel %d verlangte Level %d, erreicht ist Level %d." % [quarter_of(state), goal_target(state), level_of(state)]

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
		return "Viertel geschafft, " + pieces(loot)
	if completed:
		return "+%d Level, %s" % [int(receipt["level_after"]) - int(receipt["level_before"]), pieces(loot)]
	return pieces(loot) if loot > 0 else ""

## Volle Durchgänge dieses Belegs.
static func passes(receipt: Dictionary) -> int:
	return int(receipt["level_after"]) - int(receipt["level_before"])

static func _full_word(receipt: Dictionary) -> String:
	return "voll" if passes(receipt) <= 1 else "%d× voll" % passes(receipt)

## „Level 10 → 13“, im Viertel gezählt.
static func levels_text(receipt: Dictionary) -> String:
	var base := int(receipt.get("base", 0))
	return "Level %d → %d" % [int(receipt["level_before"]) - base, int(receipt["level_after"]) - base]

## „Preis 2.020 → 3.080“: was der nächste volle Balken vor und nach der Hand kostet.
static func price_text(receipt: Dictionary) -> String:
	return "Preis %s → %s" % [points(float(receipt["price_before"])), points(float(receipt["price_after"]))]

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
		var receipt: Dictionary = preview["receipt"]
		if i == Stage.CENTER and why == "" and bool(receipt.get("completed", false)):
			# Die Punkte stehen in der Grube; hier hängt die Entscheidung am Preis danach.
			var secures := bool(receipt.get("secures", false))
			return ["%s, %s · %s" % [("Geschafft: " if secures else "") + levels_text(receipt),
				pieces(int(receipt["loot_count"])), price_text(receipt)], TONE_GOOD if secures else TONE_ASK]
		var said: Array[String] = []
		for part: String in [gain_text(state, i, preview), why]:
			if part != "":
				said.append(part)
		if not bool(receipt.get("completed", false)) and why == "":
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

## Die Rückfrage vor dem Beenden, solange Hände übrig sind ({} = sofort beenden). In der letzten Ziel-Etappe endet damit
## der Lauf, die Energie nützt dann nichts mehr.
static func finish_card(state: Dictionary) -> Dictionary:
	var left := int(state.get("hands_left", 0))
	if not bool(state.get("can_finish", false)) or left <= 0:
		return {}
	var last := quarter_of(state) >= Stage.QUARTERS and goal_target(state) > 0
	var stays := "1 Hand bleibt" if left == 1 else "%d Hände bleiben" % left
	var said := stays if last else "%s: +%d Energie" % [stays, int(state.get("finish_energy", left))]
	if encore_open(state):
		said = "Die Zugabe verfällt" if last else "Die Zugabe verfällt ohne Energie"
	var run := run_text(state)
	return {"headline": "LAUF BEENDEN?" if last else "ETAPPE BEENDEN?", "tone": TONE_ASK,
		"question": said + (" · " + run if run != "" else "")}

## Der Kopf der Auszahlung aus GameRun.last_win; ungespielte Hände stehen in einer zweiten Zeile.
static func win_text(win: Dictionary) -> String:
	if win.is_empty():
		return ""
	var number := int(win["number"])
	var out := "%s · Level %d" % ["Viertel %d geschafft" % int(win["quarter"]) if bool(win["goal_stage"]) else "Etappe %d" % number, int(win["level"])]
	if bool(win["goal_stage"]):
		out += " · Lauf %d/%d" % [int(win["run_level"]), int(win["run_goal"])]
	elif int(win["levels"]) > 0:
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
			hint = "Jedes für sich gewürfelt; was und wie selten, zeigt sich in der Grube."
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

## Das laufende, sonst das nächste Viertel: {goal („4/10“, mit Vorschau NACH der Hand), tone}; {} = der Stand kennt keines.
static func goal_card(state: Dictionary, preview := {}) -> Dictionary:
	var goal := goal_of(state)
	if goal.is_empty():
		return {}
	var shown: Dictionary = preview.get("state", state)
	var level := level_of(shown)
	return {"goal": "%d/%d" % [level, int(goal["target"])],
		"tone": goal_tone(level - int(goal["target"]), goal, int(shown.get("hands_left", 0)))}

## Rot erst, wenn das Viertel fällig wird: eine Etappe davor mit mehr als einem Drittel Rückstand, in ihr mit den letzten Händen.
static func goal_tone(ahead: int, goal: Dictionary, hands_left: int) -> String:
	if ahead >= 0:
		return TONE_GOOD
	var late := hands_left <= 2 if bool(goal["active"]) else int(goal["away"]) <= 1 and -ahead * 3 > duty_of(goal)
	return TONE_DANGER if late else TONE_ASK

## Der ganze Lauf: {text („18/50“), now, after (0 bis 1), tone}; {} = unbekannt.
## Geprüft wird das Laufziel erst mit dem letzten Viertel, vorher warnt es nie.
static func run_card(state: Dictionary, preview := {}) -> Dictionary:
	var before: Dictionary = goal_of(state).get("run", {})
	if before.is_empty():
		return {}
	var shown: Dictionary = preview.get("state", state)
	var run: Dictionary = goal_of(shown)["run"]
	var left := int(run["left"])
	var tone := TONE_GOOD if left == 0 else TONE_CALM
	if left > 0 and quarter_of(state) >= Stage.QUARTERS and goal_card(state, preview)["tone"] == TONE_DANGER:
		tone = TONE_DANGER
	var whole := maxf(1.0, float(run["goal"]))
	var now := clampf(float(before["level"]) / whole, 0.0, 1.0)
	return {"text": "%d/%d" % [int(run["level"]), int(run["goal"])], "now": now, "after": maxf(now, clampf(float(run["level"]) / whole, 0.0, 1.0)), "tone": tone}

## Die Status-Zeile der Theke: „Viertel 2: Level 10 bis Etappe 6 · Lauf 14/50“, "" = der Stand kennt kein Ziel.
static func shop_line(state: Dictionary) -> String:
	var goal := goal_of(state)
	if goal.is_empty():
		return ""
	return "Viertel %d: Level %d bis Etappe %d · %s" % [int(goal["quarter"]), int(goal["target"]), int(goal["number"]), run_text(state)]

## „Lauf 14/50“, "" = der Stand kennt den Lauf nicht.
static func run_text(state: Dictionary) -> String:
	var run: Dictionary = goal_of(state).get("run", {})
	return "Lauf %d/%d" % [int(run["level"]), int(run["goal"])] if not run.is_empty() else ""

## Das Viertel unter dem Zeiger: was es bis wann verlangt und was dem ganzen Lauf noch fehlt.
static func peek_goal(state: Dictionary) -> Dictionary:
	var goal := goal_of(state)
	if goal.is_empty():
		return {}
	var quarter := quarter_of(state)
	var last := quarter >= Stage.QUARTERS
	var run: Dictionary = goal["run"]
	var line := "Viertel %d: Level %d bis Etappe %d, sonst endet der Lauf." % [quarter, int(goal["target"]), int(goal["number"])]
	if run_won(state):
		line = "Alle %d Viertel sind geschafft." % Stage.QUARTERS
	elif level_of(state) >= int(goal["target"]):
		line = "Viertel %d ist sicher, %s." % [quarter, "mit Etappe %d endet der Lauf" % int(goal["number"]) if last
			else "nach Etappe %d zählt es wieder ab 0" % int(goal["number"])]
	var left := int(run["left"])
	var hint := "Das Laufziel ist erreicht: Level %d von %d." % [int(run["level"]), int(run["goal"])]
	if left > 0:
		hint = "Im Lauf %s noch %d Level" % ["fehlt" if left == 1 else "fehlen", left]
		var parts := Stage.QUARTERS - quarter + 1
		hint += "." if last else ", das sind %d je Viertel." % ceili(float(left) / float(parts))
	return {"line": line, "hint": hint, "tone": TONE_ASK}

## Was der Lauf jetzt wert ist: {value, bonus („×2,5“, "" = keiner), pending ("" = kein Angebot wartet)}; {} = unbekannt.
static func prestige_card(state: Dictionary) -> Dictionary:
	var prestige: Dictionary = state.get("prestige", {}) if Prestige.ENABLED else {}
	if prestige.is_empty():
		return {}
	var bonus := Prestige.step_bonus(int(prestige["step"])) * Prestige.deal_bonus(int(prestige["deals"]))
	return {"value": BigNumber.short(float(prestige["worth"])), "bonus": BigNumber.factor(bonus, 2) if bonus > 1.0 else "",
		"pending": "%s mit Level %d" % [BigNumber.factor(Prestige.deal_bonus(1)), int(goal_of(state).get("target", 0))] if bool(prestige["pending"]) else ""}

## Der Wert des Laufs unter dem Zeiger; vor dem ersten Ziel zahlt Aufgeben nichts.
static func peek_prestige(state: Dictionary) -> Dictionary:
	var prestige: Dictionary = state.get("prestige", {}) if Prestige.ENABLED else {}
	if prestige.is_empty():
		return {}
	var parts: Array[String] = []
	if int(prestige["step"]) > 0:
		parts.append("Startkosten %s" % BigNumber.factor(Prestige.step_bonus(int(prestige["step"]))))
	if int(prestige["deals"]) > 0:
		parts.append("Angebote %s" % BigNumber.factor(Prestige.deal_bonus(int(prestige["deals"]))))
	var hint := "Darin: %s. " % ", ".join(parts) if not parts.is_empty() else ""
	if bool(prestige["pending"]):
		hint += "Mit dem nächsten Ziel %s." % BigNumber.factor(Prestige.deal_bonus(1))
	if float(prestige["now"]) <= 0.0:
		return {"line": "Aufgeben zahlt erst ab dem ersten Ziel.", "tone": TONE_CALM,
			"hint": hint.strip_edges() if hint != "" else "Jedes Level macht den Lauf mehr wert."}
	return {"line": "Endet der Lauf jetzt: %s Prestige" % BigNumber.short(float(prestige["now"])), "tone": TONE_ASK,
		"hint": hint.strip_edges() if hint != "" else "Jedes Level macht ihn mehr wert."}

## Die MARKEN, die nach dem Lauf je eine Wahl bringen: [{level, share (Weg von der vorigen Marke hierher, 1 = erreicht)}].
static func choice_marks(state: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if (state.get("prestige", {}) as Dictionary).is_empty() or not Prestige.ENABLED:
		return out
	var before := 0
	for mark in RunChoices.MARKS:
		out.append({"level": mark, "share": clampf(float(run_level_of(state) - before) / float(mark - before), 0.0, 1.0)})
		before = mark
	return out

## Dieselben unter dem Zeiger: was schon verdient ist und wann die nächste kommt.
static func peek_choices(state: Dictionary) -> Dictionary:
	var marks := choice_marks(state)
	if marks.is_empty():
		return {}
	var open := marks.filter(func(mark: Dictionary) -> bool: return float(mark["share"]) < 1.0)
	var won := marks.size() - open.size()
	var line := "Alle %d Wahlen verdient" % won if open.is_empty() else "Nächste Wahl ab Level %d" % int(open[0]["level"])
	return {"line": line, "tone": TONE_GOOD if open.is_empty() else TONE_ASK,
		"hint": "Nach dem Lauf baut jede Wahl ein Ding dauerhaft aus. Wer vor dem ersten Ziel aufgibt, bekommt keine."}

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
		out["hint"] = "Unter der Regel bleibt keine Kombination."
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
		var text := "%s, %s Beute. %s." % [levels_text(receipt), pieces(int(receipt["loot_count"])), price_text(receipt)]
		if bool(receipt.get("secures", false)):
			text += " Das Viertel ist geschafft."
		return text
	var raised := int(receipt.get("raised", 0))
	var full := capital(_full_word(receipt))
	var said := "%s: %s mehr an %s." % [full, pieces(passes(receipt)),
		"1 offenen Abschnitt" if raised == 1 else "%d offenen Abschnitten" % raised] if i == Stage.AMOUNT \
		else "%s: Aufstieg %s → %s." % [full, percent(float(state["rise_chance"])), percent(float(receipt["rise_chance"]))]
	var wasted := float(receipt.get("wasted", 0.0))
	return said + (" %s verfallen." % points_words(wasted) if wasted >= 1.0 else "")

## Die HANDLEISTE: {hands (jede verbrauchte Hand: {points, fumble}), ghost (Punkte der gezeigten Hand, −1 = keine), left (Hände,
## die danach bleiben), need (was jede Hand bis zum Ziel bringen muß, mit Vorschau NACH der Hand), need_text, average, tone,
## columns (Hände einer Etappe), encore (GameRun.ENCORE_…, "" = keine Zugabe)}. Nach dem Sieg steht noch die gewonnene Etappe. Alarm schlägt der Schnitt nur in der Ziel-Etappe.
static func log_card(state: Dictionary, preview := {}) -> Dictionary:
	var shown: Dictionary = preview.get("state", state)
	var average := float(state.get("average_hand", 0.0))
	var due := bool(goal_of(state).get("active", false))
	var tone: String = {GameRun.MARGIN_SHORT: TONE_DANGER, GameRun.MARGIN_TIGHT: TONE_ASK,
		GameRun.MARGIN_GOOD: TONE_GOOD}.get(String(shown.get("margin", "")) if due else "", TONE_CALM)
	var beaten := float(shown.get("points_needed", 0.0)) <= 0.0
	var need := 0.0 if beaten else float(shown.get("needed_per_hand", 0.0))
	return {"hands": state.get("hand_log", []), "ghost": hand_points(preview) if not preview.is_empty() else -1.0,
		"left": int(shown.get("hands_left", 0)) if running(state) else 0, "need": need,
		"need_text": "" if beaten else "%s je Hand" % points(need),
		"average": "Schnitt %s je Hand" % points(average) if average > 0.0 else "", "tone": tone,
		"columns": int(state.get("hands_per_stage", stage_hands())), "encore": String(shown.get("encore", ""))}

## Das Feld unten: in der Etappe die Beute in der Grube und der Preis des Fumbles, sonst die Blöcke, die noch eine
## Prägung annehmen: {title, side, side_tone, pieces: [{kind, tier}], more (weitere Stücke), blocks: [bool], gone (hergegebene)}.
const STAKE_PIECES := 6
static func stake_card(state: Dictionary, loot: Array, fumble := "") -> Dictionary:
	var out := {"title": "Beute", "side": "", "side_tone": TONE_DANGER, "pieces": [], "more": 0, "blocks": [], "gone": []}
	if not running(state):
		var free := int(state.get("presses_left", 0))
		out.merge({"title": "Prägen", "side": "%d frei" % free if free > 0 else "fertig",
			"side_tone": TONE_ASK if free > 0 else TONE_CALM, "blocks": state.get("pressable", []),
			"gone": state.get("retired", [])}, true)
		return out
	if fumble != "" and not loot.is_empty():
		out["side"] = fumble
	var fits := loot.size() if loot.size() <= STAKE_PIECES else STAKE_PIECES - 1
	for item: Dictionary in loot.slice(0, fits):
		out["pieces"].append({"kind": String(item["kind"]), "tier": int(item["tier"])})
	out["more"] = loot.size() - fits
	return out

## Wie weit die Mitte auf dem Weg zum Viertelziel ist (0 bis 1), jetzt und nach der gezeigten Hand.
static func progress(state: Dictionary, preview := {}) -> Dictionary:
	var target := maxi(1, int(goal_of(state).get("target", 1)))
	var now := _reach(state, target)
	return {"now": now, "after": maxf(now, _reach(preview.get("state", state), target)), "target": target}

static func _reach(state: Dictionary, target: int) -> float:
	var bar := bar_of(state, Stage.CENTER)
	if bar.is_empty():
		return 0.0
	return clampf((float(level_of(state)) + level_share(state)) / float(target), 0.0, 1.0)

## Wie voll die Mitte zum nächsten Level steht (0 bis 1).
static func level_share(state: Dictionary) -> float:
	var bar := bar_of(state, Stage.CENTER)
	return clampf(float(bar["points"]) / maxf(1.0, float(bar["goal"])), 0.0, 1.0) if not bar.is_empty() else 0.0

## Die vier VIERTEL, je {state ("done", "now", "ahead"), levels, factor}; nach dem letzten sind alle "done".
static func quarters(state: Dictionary) -> Array:
	return goal_of(state).get("quarters", [])

const STAGE_DONE := "done"
const STAGE_NOW := "now"
const STAGE_NEXT := "next"
const STAGE_AHEAD := "ahead"

## Alle Etappen des Laufs in Folge, je {number, quarter (ab 0), goal (die Ziel-Etappe), state (STAGE_…; NEXT = im Laden die nächste),
## levels (-1 = noch nicht gespielt), hands (GameRun.hand_log), left (offene Hände), need (Punkte je Hand), missing (Level bis zum
## Viertelziel), factor}. Mit preview steht die laufende NACH der gezeigten Hand, ghost sind deren Punkte (-1 = keine).
static func stages_of(state: Dictionary, preview := {}) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var plates := quarters(state)
	if plates.is_empty():
		return out
	var shown: Dictionary = preview.get("state", state)
	var history: Array = state.get("history", [])
	var number := int(state.get("number", 1))
	var phase := String(state.get("phase", ""))
	var live := phase == "running" or phase == "lost"
	var upcoming := number + 1 if phase == "won" else number
	var booked := 0
	for entry: Dictionary in history:
		booked += int(entry["levels"])
	var card := log_card(state, preview)
	var after := goal_of(shown)
	for n in range(1, Stage.LAST_STAGE + 1):
		var quarter := Stage.goal_index(n) - 1
		var plate: Dictionary = plates[quarter]
		var entry := {"number": n, "quarter": quarter, "goal": Stage.is_goal_stage(n), "state": STAGE_AHEAD, "levels": -1, "hands": [],
			"left": 0, "need": 0.0, "ghost": -1.0, "factor": plate["factor"],
			"missing": maxi(0, int(plate["target"]) - (int(after["level"]) if plate["state"] == "now" else 0))}
		if n < upcoming:
			var was: Dictionary = history[n - 1] if n <= history.size() else {}
			entry.merge({"state": STAGE_DONE, "levels": int(was.get("levels", 0)), "hands": was.get("hands", []), "missing": 0}, true)
		if n == number and live:
			entry.merge({"state": STAGE_NOW, "levels": int(after["run"]["level"]) - booked, "hands": card["hands"], "left": card["left"],
				"need": card["need"], "ghost": card["ghost"]}, true)
		elif n == upcoming and plate["state"] == "now":
			entry["state"] = STAGE_NEXT
		out.append(entry)
	return out

## Was eine Hand brachte: „Hand 2: 2.600 Punkte an der Mitte“, darunter die Level.
static func peek_hand(stage: Dictionary, i: int) -> Dictionary:
	var hands: Array = stage.get("hands", [])
	if i < 0 or i >= hands.size():
		return {}
	var hand: Dictionary = hands[i]
	var levels := int(hand["levels"])
	var gained := "" if levels <= 0 else "Sie brachte %s Level." % ("ein" if levels == 1 else str(levels))
	if bool(hand["fumble"]):
		return {"line": "Hand %d: Fumble" % (i + 1), "hint": gained, "tone": TONE_DANGER}
	return {"line": "Hand %d: %s" % [i + 1, points_words(float(hand["points"]))],
		"hint": ("Sie ging an die %s. %s" % [bar_name(int(hand["bar"])), gained]).strip_edges(), "tone": TONE_ASK}

## Der Schnitt der Etappe gegen das, was jede Hand noch bringen muß; {} = noch keiner.
static func peek_average(state: Dictionary) -> Dictionary:
	var card := log_card(state)
	if String(card["average"]) == "":
		return {}
	return {"line": card["average"], "tone": card["tone"],
		"hint": "Das Viertelziel ist erreicht." if float(card["need"]) <= 0.0 else "Bis zum Viertelziel braucht jede Hand %s." % points_words(float(card["need"]))}

static func tone_color(tone: String) -> Color:
	match tone:
		TONE_ASK:
			return StageBarsView.GOLD
		TONE_DANGER:
			return StageBarsView.RED
		TONE_GOOD:
			return StageBarsView.GREEN
	return StageBarsView.INK
