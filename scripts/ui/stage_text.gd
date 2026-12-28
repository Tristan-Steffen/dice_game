class_name StageText
extends RefCounted
## Alle Texte der Etappe als reine Funktion von GameRun.stage_state() und der Vorschau eines Balkens.
## Vorschau = preview_assign(), dazu {free (Punkte ohne Regeln), broken (ids), hidden (Zahl der Würfel, die dort nicht
## zählen), facts (GameRun.hand_facts), key (gewertete Kombination)}.

const NONE := "–"
const TONE_CALM := "calm"
const TONE_ASK := "ask"
const TONE_DANGER := "danger"
const TONE_GOOD := "good"

const LOST_WORD := "LAUF VERLOREN"
const FULL_WORD := "VOLL"
const GOAL_WORD := "ZIEL ERREICHT"
const SECURED_WORD := "GESICHERT"
const ASK_BAR := "Klick auf den Balken, der sie bekommt"
const ASK_RULE := "Welche Regel gilt hier ab jetzt?"
const WORTHLESS := "Zählt an diesem Balken nicht"
const COUNT_WORDS: Array[String] = ["kein", "ein", "zwei", "drei", "vier", "fünf", "sechs"]
const BAR_NAMES: Array[String] = ["Menge", "Mitte", "Seltenheit"]
const BAR_SIDES: Array[String] = ["links", "in der Mitte", "rechts"]

## Was unter dem Balken Platz hat: Teile, die StageBarsView.part_at meldet. Darunter zählen die Abschnitte.
const PART_RULE := 100
const PART_FOOT := 200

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

## Der Hand-Zähler auf dem Rahmen der Grube.
static func hands_counter(state: Dictionary) -> String:
	if not running(state):
		return ""
	var left := int(state.get("hands_left", 0))
	return "1 HAND" if left == 1 else "%d HÄNDE" % left

static func header(state: Dictionary) -> String:
	if bool(state.get("endless", false)):
		return "Endlos · Etappe %d" % int(state.get("number", 1))
	return "Etappe %d von %d" % [int(state.get("number", 1)), int(state.get("count", GameRun.STAGE_COUNT))]

static func bar_of(state: Dictionary, i: int) -> Dictionary:
	var bars: Array = state.get("bars", [])
	return bars[i] if i >= 0 and i < bars.size() else {}

## „Menge“, „Mitte“, „Seltenheit“.
static func bar_name(i: int) -> String:
	return BAR_NAMES[i]

## Der Titel über dem Balken samt Stand.
static func bar_title(state: Dictionary, i: int) -> String:
	match i:
		Stage.AMOUNT:
			var chance := float(state.get("amount_chance", 0.0))
			return "MENGE" + (" +" + percent(chance) if chance > 0.0 else "")
		Stage.RARITY:
			return "SELTENHEIT " + percent(float(state.get("rise_chance", 0.0)))
	return goal_text(state)

## „ZIEL 1×“, bei mehreren „ZIEL 0 / 2“, erreicht „GESICHERT“.
static func goal_text(state: Dictionary) -> String:
	if bool(state.get("secured", false)):
		return SECURED_WORD
	var quota := int(state.get("quota", 1))
	return "ZIEL 1×" if quota == 1 else "ZIEL %d / %d" % [int(state.get("quota_done", 0)), quota]

## Was die Menge für jedes Stück heißt.
static func amount_text(chance: float) -> String:
	if chance <= 0.001:
		return "je Abschnitt +%s auf ein zweites Stück" % percent(Stage.AMOUNT_STEP)
	var sure := floori(chance + 0.001)
	var rest := chance - sure
	var words := ["zweites", "drittes", "viertes", "fünftes"]
	var more := "%s Chance auf ein %s Stück" % [percent(rest), words[sure] if sure < words.size() else "weiteres"]
	if sure == 0:
		return more
	var fix := "jedes Stück %s" % times_word(sure + 1)
	return fix if rest <= 0.001 else "%s, %s auf ein %s" % [fix, percent(rest), words[sure] if sure < words.size() else "weiteres"]

static func times_word(count: int) -> String:
	return {2: "doppelt", 3: "dreifach", 4: "vierfach"}.get(count, "%dfach" % count)

static func rise_text(state: Dictionary) -> String:
	return "%s Aufstieg je Stück" % percent(float(state.get("rise_chance", 0.0)))

## „danach: A oder B“.
static func next_text(bar: Dictionary) -> String:
	var next: Array = bar.get("next", [])
	return "danach: %s" % (rule_names(next) if not next.is_empty() else "keine neue Regel")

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

## Der kurze Satz auf der Taste der Regel-Wahl.
static func option_text(rule: Dictionary) -> String:
	return rule_short(rule) if String(rule["group"]) == BarRule.GROUP_PIPS else String(rule["mark"])

static func rule_names(rules: Array) -> String:
	return " oder ".join(rules.map(func(rule: Dictionary) -> String: return String(rule["name"])))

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

## Der knappe Name eines Stücks: ohne Art und Seltenheit, die sagt seine Farbe (piece_tint).
static func piece_name(piece: Dictionary) -> String:
	var text := String(piece.get("name", piece_label(piece)))
	for word: String in Pack.RARITY_ADJECTIVES.values():
		text = text.trim_prefix(word + " ")
	return text

static func piece_tint(piece: Dictionary, otherwise: Color) -> Color:
	return Pack.rarity_color(int(piece["tier"])) if piece.has("tier") else otherwise

## Die Art eines Abschnitts der Mitte; der große nennt seine Chips.
static func kind_text(slot: Dictionary) -> String:
	return String(slot["label"]) + (" + $%d" % int(slot["money"]) if int(slot["money"]) > 0 else "")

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

static func lost_text(reason: String) -> String:
	return "Keine Hand mehr, das Ziel ist nicht erreicht." if reason == Stage.LOST_NO_GOAL else ""

static func loses(preview: Dictionary) -> bool:
	return String(preview.get("lost_reason", "")) != ""

static func hand_points(preview: Dictionary) -> float:
	return float((preview.get("receipt", {}) as Dictionary).get("points", 0.0))

## Rot malt, was nichts bringt oder den Lauf kostet.
static func bad(preview: Dictionary) -> bool:
	return not preview.is_empty() and (loses(preview) or bool(preview.get("doomed", false)) or hand_points(preview) <= 0.0)

## „270 Punkte“, unter einer Regel „105 statt 270“.
static func value_text(preview: Dictionary) -> String:
	var value := hand_points(preview)
	var free := float(preview.get("free", value))
	return "%s statt %s" % [points(value), points(free)] if value < free - 0.5 else points_words(value)

static func _loss_text(preview: Dictionary) -> String:
	if loses(preview):
		return LOST_WORD
	return "zu wenig Hände fürs Ziel" if bool(preview.get("doomed", false)) else ""

## Was die Hand am Balken i auslöst ("" = nur Punkte).
static func gain_text(state: Dictionary, i: int, preview: Dictionary) -> String:
	var receipt: Dictionary = preview["receipt"]
	var fresh := (receipt.get("sections", []) as Array).size()
	var full := "voll, " if bool(receipt.get("completed", false)) else ""
	match i:
		Stage.AMOUNT:
			return "%s%s → %s" % [full, percent(float(state["amount_chance"])), percent(float(receipt["amount_chance"]))] if fresh > 0 else ""
		Stage.RARITY:
			return "%s%s → %s" % [full, percent(float(state["rise_chance"])), percent(float(receipt["rise_chance"]))] if fresh > 0 else ""
	if bool(receipt.get("secures", false)):
		return "Ziel erreicht"
	var kinds: Array = receipt.get("kinds", [])
	var names: Array = kinds.map(func(slot: Dictionary) -> String: return PotPrize.KIND_NAMES[slot["kind"]])
	if names.is_empty():
		return full.trim_suffix(", ") if full != "" else ("1 Abschnitt" if fresh == 1 else ("%d Abschnitte" % fresh if fresh > 1 else ""))
	return full + (" und ".join(names) if names.size() <= 2 else "%d Stücke Beute" % names.size())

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

## Die Fußzeile eines Balkens: [Text, Ton]. Mit Vorschau sagt sie, was die Hand hier wert ist.
static func bar_foot(state: Dictionary, i: int, preview := {}) -> Array:
	var bar := bar_of(state, i)
	if not preview.is_empty():
		var why := rule_text(bar, preview)
		if hand_points(preview) <= 0.0:
			return ["%s: %s" % [value_text(preview), why if why != "" else WORTHLESS.to_lower()], TONE_DANGER]
		var loss := _loss_text(preview)
		var said := gain_text(state, i, preview)
		if loss != "":
			said = loss
		elif said == "":
			said = why
		return [value_text(preview) + (": " + said if said != "" else ""), TONE_DANGER if loss != "" else TONE_ASK]
	if bool(bar.get("choosing", false)):
		return [ASK_RULE, TONE_ASK]
	match i:
		Stage.AMOUNT:
			return [capital(amount_text(float(state.get("amount_chance", 0.0)))), TONE_CALM]
		Stage.RARITY:
			return [rise_text(state), TONE_CALM]
	return [next_text(bar), TONE_CALM]

# --- Grube -------------------------------------------------------------------------

static func pit_number(value: float) -> String:
	return "1 PUNKT" if is_equal_approx(value, 1.0) else "%s PUNKTE" % points(value)

## Die Gruben-Karte der Balken-Wahl; mit Vorschau steht der Wert am Balken unter dem Zeiger.
static func pit_card(state: Dictionary, i := -1, preview := {}) -> Dictionary:
	if preview.is_empty():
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
	return {"headline": "ETAPPE BEENDEN?", "tone": TONE_ASK, "question": "%s ungespielt" % ("1 Hand bleibt" if left == 1 else "%d Hände bleiben" % left)}

# --- Hub ---------------------------------------------------------------------------

## Die Auskunft unter dem Zeiger ohne liegende Hand: {line, hint, tone}, {} = nichts. part siehe PART_….
static func peek(state: Dictionary, i: int, part: int) -> Dictionary:
	var bar := bar_of(state, i)
	if bar.is_empty() or part < 0:
		return {}
	if part >= PART_FOOT:
		return _peek_next(state, i)
	if part >= PART_RULE:
		var rules: Array = bar["rules"]
		return peek_rule(rules[part - PART_RULE]) if part - PART_RULE < rules.size() else {}
	match i:
		Stage.AMOUNT:
			return {"line": "Je Abschnitt +%s Chance auf ein Doppel." % percent(Stage.AMOUNT_STEP), "tone": TONE_ASK,
				"hint": "Gilt für jedes Stück, das die Mitte danach in dieser Etappe zahlt."}
		Stage.RARITY:
			return {"line": "Jeder Abschnitt hebt diese Chance.", "tone": TONE_ASK,
				"hint": "Ein neues Stück steigt mit %s eine Seltenheit auf, dann vielleicht noch eine." % percent(float(state["rise_chance"]))}
	var kinds: Array = bar["kinds"]
	if part >= kinds.size():
		return {}
	return _peek_section(kinds[part], part)

static func _peek_section(slot: Dictionary, k: int) -> Dictionary:
	var earned: Array = slot["earned"]
	if earned.is_empty():
		return {"line": "Abschnitt %d: %s" % [k + 1, kind_text(slot)], "tone": TONE_ASK,
			"hint": "Das Stück ist mindestens selten." if bool(slot["big"]) else "Was genau und wie selten, zeigt sich, wenn es fällt."}
	var names: Array = earned.map(func(piece: Dictionary) -> String: return piece_label(piece))
	var lost := earned.filter(func(piece: Dictionary) -> bool: return bool(piece["shattered"]))
	if lost.size() == earned.size():
		return {"line": "%s: verloren." % ", ".join(names), "hint": "Ein Fumble nahm es aus der Grube.", "tone": TONE_DANGER}
	var out := {"line": ", ".join(names), "tone": TONE_ASK, "hint": item_effect(earned[0]["item"])}
	if not lost.is_empty():
		out["hint"] = "Verloren durch einen Fumble: %s." % ", ".join(lost.map(func(piece: Dictionary) -> String: return piece_label(piece)))
	return out

static func peek_rule(rule: Dictionary) -> Dictionary:
	var text := String(rule["text"])
	var combos: Array = rule.get("combos", [])
	if not combos.is_empty() and combos.size() <= 3:
		text += " Gesperrt: %s." % ", ".join(combos.map(func(key: String) -> String: return DiceScoring.label_for(key)))
	return {"line": "%s: %s" % [rule["name"], rule_short(rule)], "hint": text, "tone": TONE_ASK}

static func _peek_next(state: Dictionary, i: int) -> Dictionary:
	var bar := bar_of(state, i)
	var next: Array = bar["next"]
	if next.is_empty():
		return {"line": "Hier kommt keine neue Regel mehr.", "hint": "Voll beginnt der Balken mit einem Abschnitt mehr.", "tone": TONE_CALM}
	return {"line": "Danach zur Wahl: %s" % rule_names(next), "tone": TONE_ASK,
		"hint": " ".join(next.map(func(rule: Dictionary) -> String: return "%s: %s" % [rule["name"], rule["text"]]))}

## Die Zeilen der Hub-Seite: {line, hint, tone}. preview = die Hand am Balken hovered; option = die überfahrene Regel
## der Wahl (-1 = keine).
static func hub_lines(state: Dictionary, preview := {}, hovered := -1, option := -1) -> Dictionary:
	match String(state.get("phase", "shop")):
		"shop":
			return {"line": "Der Laden ist offen.", "tone": TONE_CALM,
				"hint": "FERTIG beginnt Etappe %d: %s bis zum Ziel." % [int(state.get("number", 1)),
					points_words(_win_points(state))]}
		"won":
			return _won_lines(state)
		"lost":
			return {"line": "Der Lauf ist verloren.", "hint": lost_text(String(state.get("lost_reason", ""))), "tone": TONE_DANGER}
	if not preview.is_empty() and hovered >= 0:
		return _hand_lines(state, preview, hovered)
	return _running_lines(state, option)

## Punkte bis zum Ziel einer frischen Etappe: die Durchgänge der Mitte, jeder einen Abschnitt länger.
static func _win_points(state: Dictionary) -> float:
	var sections := 0
	for run in int(state.get("quota", 1)):
		sections += Stage.GOAL_SECTIONS + run
	return float(state.get("section", 0.0)) * sections

## „Fülle die Mitte.“, „… zweimal.“
static func goal_order(quota: int) -> String:
	return "Fülle den mittleren Balken%s." % ("" if quota <= 1 else " " + times(quota))

static func _won_lines(state: Dictionary) -> Dictionary:
	if bool(state.get("victory", false)):
		return {"line": "Alle Etappen gewonnen!", "hint": "Hör auf dem Gipfel auf oder spiel endlos weiter.", "tone": TONE_GOOD}
	return {"line": "Etappe %d gewonnen!" % int(state.get("number", 1)), "tone": TONE_GOOD,
		"hint": "Der Laden ist offen, FERTIG beginnt Etappe %d." % (int(state.get("number", 1)) + 1)}

static func _running_lines(state: Dictionary, option: int) -> Dictionary:
	var left := int(state.get("hands_left", 0))
	var due := int(state.get("rule_choice", -1))
	if due >= 0:
		var bar := bar_of(state, due)
		if option >= 0 and option < (bar["next"] as Array).size():
			return peek_rule(bar["next"][option])
		return {"line": "Wähle die neue Regel %s." % BAR_SIDES[due], "tone": TONE_ASK,
			"hint": "%s beginnt neu, jetzt mit %s Abschnitten." % ["Die Mitte" if due == Stage.CENTER else "Der Balken", count_word(int(bar["sections"]))]}
	if bool(state.get("hand_open", false)):
		return {"line": "Die Hand liegt.", "hint": "Zeig auf einen Balken: hier steht, was sie dort wert ist.", "tone": TONE_CALM}
	if bool(state.get("secured", false)):
		return {"line": "Ziel erreicht. Beenden oder weiter?", "tone": TONE_GOOD,
			"hint": "Ein Fumble kostet auch jetzt noch Beute."}
	if bool(state.get("doomed", false)):
		return {"line": "Das reicht nicht mehr.", "tone": TONE_DANGER,
			"hint": "Für das Ziel bleiben zu wenig Hände."}
	var quota := int(state.get("quota", 1))
	if int(state.get("hands_taken", 0)) == 0 and float(bar_of(state, Stage.CENTER).get("points", 0.0)) <= 0.0:
		return {"line": goal_order(quota), "hint": "Dann ist die Etappe gewonnen. Dafür hast du %s." % hands(left), "tone": TONE_CALM}
	var last := left <= 2
	return {"line": "Noch %s bis zum Ziel." % points_words(float(state.get("points_needed", 0.0))), "tone": TONE_DANGER if last else TONE_CALM,
		"hint": ("Noch %s, ohne das Ziel ist der Lauf verloren." if last else "Noch %s.") % hands(left)}

static func _hand_lines(state: Dictionary, preview: Dictionary, i: int) -> Dictionary:
	var bar := bar_of(state, i)
	var receipt: Dictionary = preview["receipt"]
	var out := {"line": "%s: %s" % [bar_name(i), points_words(hand_points(preview))],
		"tone": TONE_DANGER if bad(preview) else TONE_ASK}
	var broken := broken_rule(bar, preview)
	if loses(preview):
		out["hint"] = "Damit ist der Lauf verloren: %s" % lost_text(String(preview["lost_reason"]))
	elif not broken.is_empty():
		out["hint"] = String(broken["text"])
	elif bool(preview.get("doomed", false)):
		out["hint"] = "Danach reichen die Hände nicht mehr für das Ziel."
	elif hand_points(preview) <= 0.0:
		out["hint"] = "Unter diesen Regeln bleibt keine Kombination."
	elif bool(receipt.get("secures", false)):
		out["hint"] = "Das Ziel ist erreicht, die Etappe ist %s." % ("gewonnen" if bool(receipt.get("won", false)) else "sicher")
	elif bool(receipt.get("completed", false)):
		var wasted := float(receipt.get("wasted", 0.0))
		out["hint"] = ("%s verfallen, " % points_words(wasted) if wasted >= 1.0 else "Voll, ") + "danach gilt hier eine Regel mehr."
	else:
		var why := rule_text(bar, preview)
		var key := String(preview.get("key", ""))
		if int(preview.get("hidden", 0)) > 0 and why != "" and key != "":
			why += ", es bleibt %s" % DiceScoring.label_for(key)
		out["hint"] = (capital(why) + "." if why != "" else "Er steht dann bei %s von %s." % [
			points(float(receipt.get("after", 0.0))), points(float(bar["goal"]))])
	return out

## Die vier Zahlen: [[Zahl, Wort, Ton] × 4]. Mit Vorschau stehen sie auf dem Stand NACH der Hand.
static func figures(state: Dictionary, preview := {}) -> Array:
	var phase := String(state.get("phase", "shop"))
	var shown: Dictionary = preview.get("state", state)
	var amount := float(shown.get("amount_chance", 0.0))
	var rise := float(shown.get("rise_chance", 0.0))
	var tail := [["+" + percent(amount) if amount > 0.001 else percent(0.0), "Menge", TONE_GOOD if amount > float(state.get("amount_chance", 0.0)) + 0.001 else TONE_CALM],
		[percent(rise), "Seltenheit", TONE_GOOD if rise > float(state.get("rise_chance", 0.0)) + 0.001 else TONE_CALM]]
	if phase == "shop":
		return [[str(stage_hands()), "Hände", TONE_CALM], [points(_win_points(state)), "bis zum Ziel", TONE_CALM]] + tail
	var won := ["%d×" % int(bar_of(shown, Stage.CENTER).get("runs", 0)), "Mitte voll", TONE_GOOD]
	if phase == "won":
		return [won, [str(int(state.get("hands_taken", 0))), "Hände gespielt", TONE_CALM]] + tail
	var short := bool(shown.get("doomed", false)) or String(shown.get("margin", "")) == GameRun.MARGIN_SHORT
	return [[str(int(shown.get("hands_left", 0))), "Hände danach" if not preview.is_empty() else "Hände", TONE_CALM],
		won if bool(shown.get("secured", false)) else [points(float(shown.get("points_needed", 0.0))), "bis zum Ziel",
			TONE_DANGER if short else TONE_CALM]] + tail

## Die drei Balken-Karten: [{name, gain, rules ([{group, short, text}]), next, kinds (die Arten der
## Mitte in einer Zeile), state ("side", "center", "ask", "off")}].
static func cards(state: Dictionary, hovered := -1) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in Stage.BAR_COUNT:
		var bar := bar_of(state, i)
		if bar.is_empty() or String(state.get("phase", "")) == "won":  # die Regeln sind mit der Etappe vorbei
			out.append({"name": BAR_NAMES[i], "gain": "", "rules": [], "kinds": "",
				"next": "Zeigt sich mit dem Beginn der Etappe.", "state": "off"})
			continue
		var next: Array = bar["next"]
		var rules: Array = bar["rules"]
		var card := {"state": "center" if i == Stage.CENTER else "side", "name": BAR_NAMES[i], "kinds": ""}
		card["gain"] = _bar_gain(state, i)
		card["next"] = "Danach zur Wahl: %s" % rule_names(next)
		if i == Stage.CENTER and not (bar["kinds"] as Array).is_empty():
			card["kinds"] = "Beute: %s" % " · ".join((bar["kinds"] as Array).map(kind_text))
		if next.is_empty():
			card["next"] = "Keine neue Regel mehr, nur mehr Abschnitte."
		elif next.size() == 1:
			card["next"] = "Danach gilt: %s" % rule_short(next[0])
		if bool(bar["choosing"]):
			card["state"] = "ask"
			card["next"] = "Wähle am Balken: %s" % rule_names(next)
		card["rules"] = rules.map(func(rule: Dictionary) -> Dictionary:
			return {"group": rule["group"], "short": capital(rule_short(rule)), "text": String(rule["text"])})
		if i == hovered:
			card["state"] = "ask"
		out.append(card)
	return out

static func _bar_gain(state: Dictionary, i: int) -> String:
	match i:
		Stage.AMOUNT:
			var chance := float(state.get("amount_chance", 0.0))
			return "+%s je Abschnitt" % percent(Stage.AMOUNT_STEP) if chance <= 0.001 else "+%s Doppel" % percent(chance)
		Stage.RARITY:
			return "%s Aufstieg" % percent(float(state.get("rise_chance", 0.0)))
	return "Gesichert" if bool(state.get("secured", false)) else capital(goal_text(state).to_lower())

static func tone_color(tone: String) -> Color:
	match tone:
		TONE_ASK:
			return StageBarsView.GOLD
		TONE_DANGER:
			return StageBarsView.RED
		TONE_GOOD:
			return StageBarsView.GREEN
	return StageBarsView.INK
