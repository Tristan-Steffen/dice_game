class_name StageText
extends RefCounted
## Alle Texte der Etappe als reine Funktion von GameRun.stage_state() und preview_assign().

const NONE := "–"
const TONE_CALM := "calm"
const TONE_ASK := "ask"
const TONE_DANGER := "danger"
const TONE_GOOD := "good"

const LOST_WORD := "LAUF VERLOREN"
const BEATEN_WORD := "BESIEGT"
const ESCAPED_WORD := "ENTKOMMEN"
const ASK_BAR := "Klick auf den Balken, der sie bekommt"
const ASK_BOSS := "Welcher Boss bekommt sie?"
const WORTHLESS := "Zählt für diesen Boss nicht"
const COUNT_WORDS: Array[String] = ["keinen", "einen", "zwei", "drei"]
const PAY_FACTOR := {2: "zweifacher", 3: "dreifacher"}

static func points(value: float) -> String:
	if value >= 1000000.0:
		return BigNumber.short(value)
	return PotReadoutView.group_digits(int(ceilf(value - 0.001)))

static func hands(count: int) -> String:
	return "1 Hand" if count == 1 else "%d Hände" % count

## Der Hand-Zähler auf dem Rahmen der Grube.
static func hands_counter(state: Dictionary) -> String:
	var phase := String(state.get("phase", ""))
	if phase != "bars" and phase != "fight":
		return ""
	var left := int(state.get("hands_left", 0))
	return "1 HAND" if left == 1 else "%d HÄNDE" % left

static func header(state: Dictionary) -> String:
	if bool(state.get("endless", false)):
		return "Endlos · Etappe %d" % int(state.get("number", 1))
	return "Etappe %d von %d" % [int(state.get("number", 1)), int(state.get("count", GameRun.STAGE_COUNT))]

static func bar_title(i: int) -> String:
	return "Balken %d" % (i + 1)

static func boss_of(state: Dictionary, i: int) -> Dictionary:
	var bars: Array = state.get("bars", [])
	return (bars[i] as Dictionary).get("boss", {}) if i >= 0 and i < bars.size() else {}

static func boss_name(state: Dictionary, i: int) -> String:
	var title := String((boss_of(state, i).get("clause", {}) as Dictionary).get("name", ""))
	return title if title != "" else "Boss %d" % (i + 1)

static func reward_text(reward: Dictionary) -> String:
	return String(reward.get("label", ""))

## Das Stück unter Abschnitt k; daß der letzte den Boss herbeiruft, sagt der Fuß des Balkens.
static func section_label(bar: Dictionary, k: int) -> String:
	var rewards: Array = bar.get("rewards", [])
	return piece_name(rewards[k]) if k < rewards.size() else ""

## Der knappe Name eines Lohns: ohne Art und Seltenheit, die sagt seine Farbe (reward_tint).
static func piece_name(reward: Dictionary) -> String:
	return _without_rarity(String(reward.get("name", reward_text(reward))))

## Die Seltenheitsfarbe eines Stücks, sonst otherwise.
static func reward_tint(reward: Dictionary, otherwise: Color) -> Color:
	return Pack.rarity_color(int(reward["tier"])) if reward.has("tier") else otherwise

static func _without_rarity(text: String) -> String:
	for word: String in Pack.RARITY_ADJECTIVES.values():
		text = text.trim_prefix(word + " ")
	return text

## Die Auskunft unter dem Zeiger: Lohn von Abschnitt k, ab Stage.SECTIONS der Boss. {line, hint, tone}, {} = nichts.
static func peek(state: Dictionary, i: int, k: int) -> Dictionary:
	var bars: Array = state.get("bars", [])
	if i < 0 or i >= bars.size() or k < 0:
		return {}
	if k >= Stage.SECTIONS:
		var boss := boss_of(state, i)
		return {"line": "%s: %s" % [boss_name(state, i), boss_reward(boss)], "tone": TONE_DANGER,
			"hint": String((boss.get("clause", {}) as Dictionary).get("text", ""))}
	var rewards: Array = bars[i]["rewards"]
	var reward: Dictionary = rewards[k] if k < rewards.size() else {}
	var text := reward_text(reward)
	if text == "":
		return {}
	return {"line": "Abschnitt %d, Beute für den Topf: %s" % [k + 1, text],
		"hint": PotPayTableView.item_effect(reward["item"]), "tone": TONE_ASK}

static func boss_reward(boss: Dictionary) -> String:
	var parts: Array[String] = []
	var piece := reward_text(boss.get("reward", {}))
	if piece != "":
		parts.append(piece)
	if int(boss.get("money", 0)) > 0:
		parts.append("$%d" % int(boss["money"]))
	return " · ".join(parts)

static func lost_text(reason: String) -> String:
	match reason:
		Stage.LOST_NO_BAR:
			return "Kein Balken voll, keine Hand mehr."
		Stage.LOST_NO_BOSS:
			return "Kein Boss besiegt, keine Hand mehr."
		Stage.LOST_ALL_IN:
			return "All in: die eine Hand reichte nicht."
	return ""

static func _lost_short(preview: Dictionary) -> String:
	var receipt: Dictionary = preview.get("receipt", {})
	if bool(receipt.get("failed", false)):
		return "%s reichen nicht: %s" % [points(float(receipt.get("points", 0.0))), LOST_WORD]
	match String(preview.get("lost_reason", "")):
		Stage.LOST_NO_BAR:
			return "kein Balken voll: %s" % LOST_WORD
		Stage.LOST_NO_BOSS:
			return "kein Boss besiegt: %s" % LOST_WORD
		"":
			return ""
	return LOST_WORD

static func loses(preview: Dictionary) -> bool:
	return String(preview.get("lost_reason", "")) != ""

## Die Fußzeile eines Balkens: [Text, Ton]. Mit Vorschau sagt sie, was die Hand hier erreicht.
static func bar_foot(state: Dictionary, i: int, preview := {}) -> Array:
	var bar: Dictionary = (state.get("bars", []) as Array)[i]
	var boss := boss_name(state, i)
	if not preview.is_empty():
		if loses(preview):
			return [_lost_short(preview), TONE_DANGER]
		var receipt: Dictionary = preview["receipt"]
		if bool(receipt.get("full", false)):
			return ["voll: %s kommt dazu" % boss, TONE_ASK]
		var won: Array[String] = []
		for k: int in receipt.get("sections", []):
			won.append(reward_text((bar["rewards"] as Array)[k]))
		if not won.is_empty():
			return ["erreicht: %s" % " und ".join(won), TONE_ASK]
		var next := int(bar.get("sections_filled", 0))
		var gap := float(bar.get("section_size", 0.0)) * (next + 1) - float(receipt.get("after", 0.0))
		return ["danach noch %s bis zum Lohn" % points(gap), TONE_CALM]
	if String(bar["boss"].get("state", "")) == Stage.BOSS_WAITING:
		return ["wartet: %s" % boss, TONE_DANGER]
	return ["Boss: %s" % boss, TONE_CALM]

## Der Kampf-Balken: [Bedingung, Lohn oder Warnung, Ton der zweiten Zeile].
static func fight_foot(state: Dictionary, i: int, preview := {}) -> Array:
	var boss := boss_of(state, i)
	var rule := String((boss.get("clause", {}) as Dictionary).get("text", ""))
	if String(boss.get("state", "")) == Stage.BOSS_ESCAPED:
		return [rule, "kein Lohn", TONE_CALM]
	if not preview.is_empty() and loses(preview):
		return [rule, _lost_short(preview), TONE_DANGER]
	if not preview.is_empty() and bool((preview["receipt"] as Dictionary).get("failed", false)):
		return [rule, "%s reichen nicht: er entkommt" % points(float(preview["receipt"]["points"])), TONE_DANGER]
	if not preview.is_empty() and bool((preview["receipt"] as Dictionary).get("beaten", false)):
		return [rule, "besiegt: %s" % boss_reward(boss), TONE_GOOD]
	return [rule, "Lohn: %s" % boss_reward(boss), TONE_ASK]

## Die Gruben-Karte: {number, question, tone}; {} = nichts zu verteilen. value = die Zahl der liegenden Hand.
static func pit_card(state: Dictionary, value: float) -> Dictionary:
	if value <= 0.0:
		return {}
	var fight := String(state.get("phase", "")) == "fight"
	return {"number": pit_number(value), "question": ASK_BOSS if fight else ASK_BAR,
		"tone": TONE_DANGER if fight else TONE_ASK}

static func pit_number(value: float) -> String:
	return "1 PUNKT" if is_equal_approx(value, 1.0) else "%s PUNKTE" % points(value)

## Die Rückfrage vor dem Ruf: nur wenn der Schnitt nicht klar reicht; "" = sofort rufen.
static func call_question(state: Dictionary) -> String:
	if not bool(state.get("can_call", false)) or String(state.get("margin", "")) == "gut":
		return ""
	return "%s je Hand nötig, dein Schnitt ist %s. Trotzdem rufen?" % [
		points(float(state.get("needed_per_hand", 0.0))), points(float(state.get("average_hand", 0.0)))]

## Aufschrift der Taste und Überschrift der Rückfrage.
static func call_word(state: Dictionary) -> String:
	return "BOSS RUFEN" if (state.get("waiting", []) as Array).size() == 1 else "BOSSE RUFEN"

## Die Rückfrage als Gruben-Karte ({} = sofort rufen).
static func call_card(state: Dictionary) -> Dictionary:
	var question := call_question(state)
	if question == "":
		return {}
	return {"headline": "%s?" % call_word(state), "question": question, "tone": TONE_DANGER}

## Die Hand wertet für diesen Boss nicht: 0 Punkte.
static func worthless_card() -> Dictionary:
	return {"headline": pit_number(0.0), "question": WORTHLESS, "tone": TONE_DANGER}

## Die Zeilen der Hub-Seite: {line, hint, tone}. preview = preview_assign des Balkens hovered.
static func hub_lines(state: Dictionary, preview := {}, hovered := -1) -> Dictionary:
	match String(state.get("phase", "shop")):
		"shop":
			return _shop_lines(state)
		"won":
			return _won_lines(state)
		"lost":
			return {"line": "Der Lauf ist verloren.", "hint": lost_text(String(state.get("lost_reason", ""))), "tone": TONE_DANGER}
		"fight":
			return _fight_lines(state, preview, hovered)
	return _bars_lines(state, preview, hovered)

static func _shop_lines(state: Dictionary) -> Dictionary:
	return {"line": "Der Laden ist offen.", "tone": TONE_CALM,
		"hint": "FERTIG beginnt Etappe %d: drei Balken zu je %s Punkten." % [int(state.get("number", 1)), points(float(state.get("goal", 0)))]}

static func _won_lines(state: Dictionary) -> Dictionary:
	if bool(state.get("victory", false)):
		return {"line": "Alle Etappen gewonnen!", "hint": "Hör auf dem Gipfel auf oder spiel endlos weiter.", "tone": TONE_GOOD}
	return {"line": "Etappe %d gewonnen!" % int(state.get("number", 1)), "tone": TONE_GOOD,
		"hint": "Der Laden ist offen, FERTIG beginnt Etappe %d." % (int(state.get("number", 1)) + 1)}

static func _bars_lines(state: Dictionary, preview: Dictionary, hovered: int) -> Dictionary:
	var pending := float(state.get("pending_points", 0.0))
	var left := int(state.get("hands_left", 0))
	var waiting: Array = state.get("waiting", [])
	if pending > 0.0:
		return {"line": "Wohin mit %s Punkten?" % points(pending), "tone": TONE_DANGER if loses(preview) else TONE_ASK,
			"hint": _bar_hint(state, preview, hovered)}
	if bool(state.get("hand_open", false)):
		return {"line": "Die Hand liegt.", "hint": "Nehmen oder neu würfeln: ohne Verbesserung ein Fumble.", "tone": TONE_CALM}
	if not waiting.is_empty():
		var line := "Ein Boss wartet. Rufen oder weiterspielen?" if waiting.size() == 1 \
			else "%d Bosse warten. Rufen oder weiterspielen?" % waiting.size()
		var hint := "Alle drei Bosse warten: mehr Lohn gibt es nicht."
		var open: Array = state.get("targets", [])
		if not open.is_empty():
			var after := waiting.size() + 1
			hint = "%s voll: %s Bosse und %s Lohn." % [bar_title(int(open[0])), COUNT_WORDS[after], PAY_FACTOR.get(after, "mehr")]
		if left <= waiting.size():
			hint = "Nur noch %s: ein besiegter Boss genügt." % hands(left)
		return {"line": line, "hint": hint, "tone": TONE_DANGER}
	if int(state.get("hands_taken", 0)) == 0:
		return {"line": "Fülle einen Balken, dann kommt sein Boss.", "tone": TONE_CALM,
			"hint": "%s: jeder Block spielt bis zu %s." % [hands(left), times(int(state.get("uses_per_block", GameRun.USES_PER_BLOCK)))]}
	return {"line": "Noch kein Boss.", "tone": TONE_CALM, "hint": "%s übrig. Wähle den Block für diese Hand." % hands(left)}

static func times(count: int) -> String:
	return ["nie", "einmal", "zweimal", "dreimal"][count] if count <= 3 else "%dmal" % count

static func _bar_hint(state: Dictionary, preview: Dictionary, hovered: int) -> String:
	if preview.is_empty() or hovered < 0:
		return "Zeig auf einen Balken: hier steht, was er bringt."
	var name := bar_title(hovered)
	if loses(preview):
		return "%s: %s" % [name, _lost_short(preview)]
	var receipt: Dictionary = preview["receipt"]
	if bool(receipt.get("full", false)):
		var wasted := float(receipt.get("wasted", 0.0))
		if wasted >= 1.0:
			return "%s wird voll: %s Punkte verfallen, sein Boss kommt dazu." % [name, points(wasted)]
		return "%s wird voll, sein Boss kommt dazu." % name
	return "%s steht dann bei %s von %s." % [name, points(float(receipt.get("after", 0.0))),
		points(float((state["bars"] as Array)[hovered]["goal"]))]

static func _fight_lines(state: Dictionary, preview: Dictionary, hovered: int) -> Dictionary:
	var standing: Array = state.get("standing", [])
	var called := 0
	for bar: Dictionary in state.get("bars", []):
		if String(bar["boss"]["state"]) in [Stage.BOSS_STANDING, Stage.BOSS_BEATEN, Stage.BOSS_ESCAPED]:
			called += 1
	var line := "Bosskampf: %d von %d Bossen stehen noch." % [standing.size(), called]
	if called == 1:
		line = "Bosskampf: %s steht noch." % boss_name(state, int(standing[0]) if not standing.is_empty() else 0)
	elif standing.size() == 1:
		line = "Bosskampf: noch 1 von %d Bossen steht." % called
	var hint := "Besiege %s mit %s." % ["ihn" if standing.size() == 1 else "sie", "der letzten Hand" if int(state.get("hands_left", 0)) == 1 else "den %s, die bleiben" % hands(int(state.get("hands_left", 0))).replace("Hände", "Händen")]
	var secured := bool(state.get("secured", false))
	if secured:
		hint = "Der Sieg ist sicher, jeder weitere Boss bringt nur noch Lohn."
	elif standing.size() > 1:
		hint = "Einer genügt zum Sieg, jeder weitere bringt mehr Lohn."
	elif standing.size() == 1:
		var last := boss_of(state, int(standing[0]))
		if String((last.get("clause", {}) as Dictionary).get("id", "")) == DealClause.ALL_IN:
			hint = "All in verzeiht nichts: seine eine Hand muß %s bringen." % points(float(last["goal"]))
	if not preview.is_empty() and hovered >= 0:
		var receipt: Dictionary = preview["receipt"]
		if loses(preview):
			hint = "%s: %s" % [boss_name(state, hovered), _lost_short(preview)]
		elif bool(receipt.get("beaten", false)):
			hint = "%s fällt, %s." % [boss_name(state, hovered),
				"die Etappe ist gewonnen" if bool(receipt.get("won", false)) else "der Sieg ist sicher"]
		elif bool(receipt.get("failed", false)):
			hint = "%s entkommt mit seinem Lohn." % boss_name(state, hovered)
		else:
			hint = "%s steht dann bei %s von %s." % [boss_name(state, hovered), points(float(receipt["after"])),
				points(float(boss_of(state, hovered)["goal"]))]
	return {"line": line, "hint": hint, "tone": TONE_GOOD if secured else TONE_DANGER}

## Die Hände einer ganzen Etappe.
static func stage_hands() -> int:
	return GameRun.BLOCK_COUNT * GameRun.USES_PER_BLOCK

## Die vier Zahlen: [[Zahl, Wort] × 4]. Mit Vorschau stehen sie auf dem Stand NACH der Hand.
static func figures(state: Dictionary, preview := {}) -> Array:
	var phase := String(state.get("phase", "shop"))
	if phase == "shop":
		return [[str(Stage.BAR_COUNT), "Balken"], [points(float(state.get("goal", 0))), "Punkte je Balken"],
			[str(stage_hands()), "Hände"], [NONE, "je Hand"]]
	if phase == "won":
		var beaten := 0
		for bar: Dictionary in state.get("bars", []):
			beaten += 1 if String(bar["boss"]["state"]) == Stage.BOSS_BEATEN else 0
		return [[str(beaten), "besiegt" if beaten == 1 else "Bosse besiegt"], [str(int(state.get("hands_left", 0))), "Hände gespart"],
			[str(int(state.get("bosses_beaten", 0))), "Bosse im Lauf"], [str(int(state.get("number", 1))), "Etappen gewonnen"]]
	var shown: Dictionary = preview.get("state", state)
	var fight := phase == "fight"
	var bosses: Array = shown.get("standing" if fight else "waiting", [])
	var word := "Bosse übrig" if fight else ("Bosse danach" if not preview.is_empty() else "Bosse")
	if bosses.size() == 1:
		word = word.replace("Bosse", "Boss")
	var need := float(shown.get("points_needed", 0.0))
	return [[str(bosses.size()), word], [points(need) if need > 0.0 else NONE, "Punkte nötig"],
		[str(int(shown.get("hands_left", 0))), "Hände übrig"],
		[points(float(shown.get("needed_per_hand", 0.0))) if need > 0.0 else NONE, "je Hand"]]

## Die drei Boss-Karten: [{name, tag, rule, reward, state}].
static func boss_cards(state: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var bars: Array = state.get("bars", [])
	var live := String(state.get("phase", "")) in ["bars", "fight", "lost"]
	for i in Stage.BAR_COUNT:
		if i >= bars.size():
			out.append({"name": "Boss %d" % (i + 1), "tag": bar_title(i), "rule": "Zeigt sich mit dem Beginn der Etappe.", "reward": "", "state": "off"})
			continue
		var boss: Dictionary = bars[i]["boss"]
		var card := {"name": boss_name(state, i), "tag": bar_title(i), "reward": boss_reward(boss),
			"rule": String((boss.get("clause", {}) as Dictionary).get("text", "")), "state": "open"}
		match String(boss["state"]):
			Stage.BOSS_WAITING:
				card.merge({"tag": "wartet", "state": "waiting"}, true)
			Stage.BOSS_STANDING:
				card.merge({"tag": "%s / %s" % [points(float(boss["points"])), points(float(boss["goal"]))], "state": "waiting"}, true)
			Stage.BOSS_BEATEN:
				card.merge({"tag": "besiegt", "state": "beaten"}, true)
			Stage.BOSS_ESCAPED:
				card.merge({"tag": "entkommen", "state": "off"}, true)
			_:
				if not live or String(state.get("phase", "")) == "fight":
					card.merge({"tag": "nicht gerufen", "state": "off"}, true)
		out.append(card)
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
