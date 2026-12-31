class_name OfferView
extends Control
## Die ANGEBOTS-Seite des Hubs, nach dem Kassieren und vor dem Laden: die Lage, was mit Laufziel oder Viertelziel geschieht, bis zu drei
## Karten mit GIBT und NIMMT, ABLEHNEN. Nimmt eine Karte einen Block, fragt die Seite erst nach ihm. Meldet nur, bucht nichts.

## block = −1, wenn die Karte keinen nimmt.
signal picked(index: int, block: int)
signal declined

const KICKER := "ANGEBOT"
const RUN_WORD := "Laufziel"
const QUARTER_WORD := "Viertelziel"
const RAISE_NOTE := "Jede Karte hebt\ndas Laufziel"
const RELIEF_NOTE := "Nur dieses Viertel"
## Im letzten Viertel sinkt beides, sonst hülfe der Nachlaß dem nicht, dem das Laufziel fehlt.
const RELIEF_BOTH_NOTE := "Das Laufziel\nsinkt mit"
const GIVES_WORD := "GIBT"
const TAKES_WORD := "NIMMT"
const TAKE_WORD := "NEHMEN"
const DECLINE_WORD := "ABLEHNEN"
const BLOCK_ASK := "Welcher Block geht?"
const BLOCK_WARNING := "Er spielt in diesem Lauf nie wieder. Alles, was auf seinen sechs Würfeln liegt, ist verloren."
const RAISE_TINT := Color("#ffb454")

const DRAW := PrestigeView.DRAW
const SIDE := PrestigeView.SIDE
const WIDE := PrestigeView.WIDE
const KICK := Rect2(SIDE, 30.0, WIDE, 40.0)
const HEAD := Rect2(SIDE, 68.0, WIDE, 92.0)
const LEAD := Rect2(SIDE, 160.0, WIDE, 54.0)
const GOAL := Rect2(SIDE, 232.0, WIDE, 108.0)
const CARD_TOP := 360.0
const CARD_TOP_BARE := 250.0
const CARD_END := 984.0
const CARD_HIGH := 196.0
const CARD_GAP := 16.0
const MAX_CARDS := 3
const HINT := Rect2(SIDE, 994.0, WIDE, 86.0)
const FOOT := Rect2(SIDE, 1100.0, WIDE, 96.0)
const ASK_HIGH := 52.0
const TILE_HIGH := 150.0
const WARN_HIGH := 92.0
const TILE_GAP := 18.0

## Überfahrene Karte, −1 = keine.
var hovered := -1

var title_label: Label
var lead_label: Label
var goal_label: Label
var goal_note: Label
var hint_label: Label
var decline_button: Button
var ask_label: Label
var warning_label: Label
var confirm_button: Button
var back_button: Button
var take_buttons: Array[Button] = []
var block_buttons: Array[Button] = []

var _offer: Dictionary = {}
var _blocks: Array = []
## Karte, die gerade nach ihrem Block fragt, und der gewählte Block.
var _asking := -1
var _block := -1
var _cards: Array[Panel] = []
var _page: Control

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true

func set_offer(offer: Dictionary, context: Dictionary) -> void:
	_offer = offer.duplicate()
	_blocks = (context.get("blocks", []) as Array).duplicate()
	_asking = -1
	_build()

func clear() -> void:
	set_offer({}, {})

func offer() -> Dictionary:
	return _offer

func cards() -> Array:
	return _offer.get("cards", [])

## Ob die Seite gerade nach einem Block fragt.
func asks_block() -> bool:
	return _asking >= 0

## Rechtsklick: von der Block-Wahl zurück zu den Karten (true = verbraucht).
func back() -> bool:
	if _asking < 0:
		return false
	_asking = -1
	_build()
	return true

## Reine Lage in eigenen Pixeln. shifted: das Ziel ändert sich, sonst rücken die Karten in seinen Platz.
static func plan_of(area: Vector2, count: int, shifted: bool) -> Dictionary:
	var k := minf(area.x / DRAW.x, area.y / DRAW.y)
	var at := (area - DRAW * k) * 0.5
	var out := {"k": k}
	var top := CARD_TOP if shifted else CARD_TOP_BARE
	for part: Array in [["kick", KICK], ["head", HEAD], ["lead", LEAD], ["goal", GOAL], ["hint", HINT],
			["decline", Rect2(FOOT.get_center().x - 160.0, FOOT.position.y, 320.0, FOOT.size.y)],
			["back", Rect2(FOOT.position, Vector2(260.0, FOOT.size.y))],
			["confirm", Rect2(FOOT.end.x - 500.0, FOOT.position.y, 500.0, FOOT.size.y)]]:
		out[part[0]] = PrestigeView._scaled(part[1], at, k)
	var n := clampi(count, 1, MAX_CARDS)
	var high := CARD_HIGH * n + CARD_GAP * (n - 1)
	var y := top + maxf(0.0, (CARD_END - top - high) * 0.5)
	var cards: Array[Rect2] = []
	for i in n:
		cards.append(PrestigeView._scaled(Rect2(SIDE, y + (CARD_HIGH + CARD_GAP) * i, WIDE, CARD_HIGH), at, k))
	out["cards"] = cards
	y = top + 8.0
	out["chosen"] = PrestigeView._scaled(Rect2(SIDE, y, WIDE, CARD_HIGH), at, k)
	y += CARD_HIGH + 24.0
	out["ask"] = PrestigeView._scaled(Rect2(SIDE, y, WIDE, ASK_HIGH), at, k)
	y += ASK_HIGH + 16.0
	var wide := (WIDE - TILE_GAP * (GameRun.BLOCK_COUNT - 1)) / float(GameRun.BLOCK_COUNT)
	var tiles: Array[Rect2] = []
	for i in GameRun.BLOCK_COUNT:
		tiles.append(PrestigeView._scaled(Rect2(SIDE + (wide + TILE_GAP) * i, y, wide, TILE_HIGH), at, k))
	out["blocks"] = tiles
	y += TILE_HIGH + 20.0
	out["warning"] = PrestigeView._scaled(Rect2(SIDE, y, WIDE, WARN_HIGH), at, k)
	return out

# --- Worte -------------------------------------------------------------------------

static func headline(kind: String) -> String:
	return {RunOffer.AHEAD: "VORSPRUNG", RunOffer.ON_TRACK: "IM PLAN", RunOffer.BEHIND: "RÜCKSTAND"}.get(kind, "")

static func headline_tint(kind: String) -> Color:
	return {RunOffer.AHEAD: CasinoStyle.CARD_BONUS, RunOffer.BEHIND: CasinoStyle.CARD_MALUS}.get(kind, StageBarsView.CYAN)

static func lead_text(lead: int) -> String:
	if lead == 0:
		return "Genau am Ziel"
	return "%d Level %s" % [absi(lead), "voraus" if lead > 0 else "zurück"]

static func shifts(offer: Dictionary) -> bool:
	return int(offer.get("goal_after", 0)) != int(offer.get("goal", 0))

static func goal_text(offer: Dictionary) -> String:
	return "%d → %d" % [int(offer["goal"]), int(offer["goal_after"])] if shifts(offer) else ""

static func goal_word(offer: Dictionary) -> String:
	return RUN_WORD if offer["of"] == RunOffer.OF_RUN else QUARTER_WORD

static func in_last_quarter(offer: Dictionary) -> bool:
	return int(offer["quarter"]) >= Stage.QUARTERS

## Was die Änderung trifft, neben den Zahlen.
static func note_text(offer: Dictionary) -> String:
	if int(offer["goal_after"]) > int(offer["goal"]):
		return RAISE_NOTE
	return RELIEF_BOTH_NOTE if in_last_quarter(offer) else RELIEF_NOTE

## Was eine Karte kostet; im Vorsprung ist der Preis die Hebung.
static func takes_text(offer: Dictionary, card: Dictionary) -> String:
	var takes := String(card.get("takes", ""))
	if takes == "" and int(offer.get("shift", 0)) > 0:
		return "Laufziel +%d Level" % int(offer["shift"])
	return takes if takes != "" else "Nichts"

## Die Bedingung unter einem Prestige-Angebot.
static func condition_text(card: Dictionary) -> String:
	return "Zählt nach dem nächsten Viertel" if card["id"] == RunOffer.PRESTIGE else ""

## Der Satz unter dem Zeiger.
static func card_hint(offer: Dictionary, card: Dictionary) -> String:
	var essence := Essence.by_id(String(card.get("essence", "")))
	if essence != null:
		return PathText.essence_hover(essence.id)
	var pack := card.get("pack") as Pack
	if pack != null:
		return PackChoiceView.title_of(pack) + ": " + PackChoiceView.effect_of(pack)
	match String(card["id"]):
		RunOffer.PRESTIGE:
			return "Endet der Lauf vor dem Ende des nächsten Viertels, zahlt diese Karte nichts."
		RunOffer.PROJECTOR:
			return "Ein Platz mehr für einen Charm, für den ganzen Lauf."
		RunOffer.SWAP_BLOCK_PROJECTOR:
			return "Du wählst den Block. Er spielt in diesem Lauf nie wieder."
		RunOffer.RELIEF_BLOCK:
			return relief_text(offer) + " Du wählst den Block, der dafür geht."
		RunOffer.RELIEF_PROJECTOR:
			return relief_text(offer) + " Sind alle Projektoren belegt, wählst du den Charm, der geht."
	return ""

static func relief_text(offer: Dictionary) -> String:
	return "Viertelziel und Laufziel sinken um %d." % -int(offer["shift"]) if in_last_quarter(offer) \
		else "Nur dieses Viertelziel sinkt, das Laufziel bleibt."

static func mark_of(card: Dictionary) -> String:
	if String(card.get("essence", "")) != "":
		return PrestigeView.Mark.ESSENCE
	return {RunOffer.PRESTIGE: PrestigeView.Mark.PRESTIGE, RunOffer.PROJECTOR: PrestigeView.Mark.PROJECTOR,
		RunOffer.SWAP_BLOCK_PROJECTOR: PrestigeView.Mark.PROJECTOR, RunOffer.SWAP_ENERGY_STAMP: PrestigeView.Mark.STAMP,
		RunOffer.RELIEF_PROJECTOR: PrestigeView.Mark.GOAL, RunOffer.RELIEF_BLOCK: PrestigeView.Mark.GOAL}.get(card["id"], PrestigeView.Mark.MONEY)

## Legendäres ist gold, Prestige trägt seine Farbe, ein Nachlaß ist grün.
static func tint_of(card: Dictionary) -> Color:
	match mark_of(card):
		PrestigeView.Mark.ESSENCE, PrestigeView.Mark.STAMP:
			return Pack.rarity_color(Pack.RARITY_LEGENDARY)
		PrestigeView.Mark.PRESTIGE:
			return PrestigeView.PRESTIGE_COLOR
		PrestigeView.Mark.GOAL:
			return CasinoStyle.CARD_BONUS
		PrestigeView.Mark.MONEY:
			return CasinoStyle.MONEY
	return PrestigeView.INK

# --- Aufbau ------------------------------------------------------------------------

func _build() -> void:
	if _page != null:
		remove_child(_page)
		_page.queue_free()
		_page = null
	hovered = -1
	_block = -1
	_cards.clear()
	take_buttons.clear()
	block_buttons.clear()
	if _offer.is_empty() or size.x < 40.0:
		return
	_page = Control.new()
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_page)
	_page.size = size
	var kind := String(_offer["kind"])
	var plan := plan_of(size, cards().size(), shifts(_offer))
	var k: float = plan["k"]
	var tint := headline_tint(kind)
	PrestigeView.put_label(_page, plan["kick"], KICKER, 38.0 * k, PrestigeView.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	title_label = PrestigeView.put_label(_page, plan["head"], headline(kind), 82.0 * k, tint, HORIZONTAL_ALIGNMENT_CENTER)
	lead_label = PrestigeView.put_label(_page, plan["lead"], lead_text(int(_offer["lead"])), 48.0 * k, PrestigeView.INK, HORIZONTAL_ALIGNMENT_CENTER)
	goal_label = null
	if shifts(_offer):
		_build_goal(plan["goal"], k)
	if asks_block():
		_build_block_page(plan, k)
	else:
		_build_cards(plan, k)

func _build_goal(box: Rect2, k: float) -> void:
	var raised := int(_offer["goal_after"]) > int(_offer["goal"])
	var tint := RAISE_TINT if raised else CasinoStyle.CARD_BONUS
	var panel := PrestigeView.put_panel(_page, box, k, Color(tint, 0.7))
	var high := box.size.y
	PrestigeView.put_label(panel, Rect2(26.0 * k, 0.0, 260.0 * k, high), goal_word(_offer), 36.0 * k, PrestigeView.INK)
	goal_label = PrestigeView.put_label(panel, Rect2(296.0 * k, 0.0, 300.0 * k, high), goal_text(_offer), 68.0 * k, tint, HORIZONTAL_ALIGNMENT_CENTER)
	goal_note = PrestigeView.put_label(panel, Rect2(616.0 * k, 0.0, 320.0 * k, high), note_text(_offer), 34.0 * k,
		PrestigeView.MUTED, HORIZONTAL_ALIGNMENT_RIGHT, true)

func _build_cards(plan: Dictionary, k: float) -> void:
	for i in mini(cards().size(), MAX_CARDS):
		var panel := _build_card(plan["cards"][i], cards()[i], k)
		var button := PrestigeView.put_button(panel, Rect2(734.0 * k, 52.0 * k, 206.0 * k, 92.0 * k), TAKE_WORD, 34.0 * k, CasinoStyle.GOLD)
		button.pressed.connect(_take.bind(i))
		take_buttons.append(button)
		_cards.append(panel)
	hint_label = PrestigeView.put_label(_page, plan["hint"], "", 34.0 * k, PrestigeView.MUTED, HORIZONTAL_ALIGNMENT_CENTER, true)
	decline_button = PrestigeView.put_button(_page, plan["decline"], DECLINE_WORD, 36.0 * k, HubView.STEEL)
	decline_button.pressed.connect(func() -> void: declined.emit())

## Eine Karte ohne Knopf: links ihr Zeichen, daneben GIBT und NIMMT.
func _build_card(box: Rect2, card: Dictionary, k: float) -> Panel:
	var panel := PrestigeView.put_panel(_page, box, k)
	var tint := tint_of(card)
	var frame := PrestigeView.put_panel(panel, Rect2(22.0 * k, 24.0 * k, 148.0 * k, 148.0 * k), k, Color(tint, 0.8))
	var mark := PrestigeView.put_mark(frame, Rect2(26.0 * k, 26.0 * k, 96.0 * k, 96.0 * k), mark_of(card), tint)
	if mark.kind == PrestigeView.Mark.GOAL:
		mark.word = "−%d" % (int(_offer["goal"]) - int(_offer["goal_after"]))
	var condition := condition_text(card)
	PrestigeView.put_label(panel, Rect2(192.0 * k, 16.0 * k, 122.0 * k, 88.0 * k), GIVES_WORD, 31.0 * k, CasinoStyle.CARD_BONUS)
	PrestigeView.put_label(panel, Rect2(318.0 * k, 16.0 * k, 404.0 * k, (50.0 if condition != "" else 88.0) * k), String(card["gives"]),
		40.0 * k, tint, HORIZONTAL_ALIGNMENT_LEFT, condition == "")
	if condition != "":
		PrestigeView.put_label(panel, Rect2(318.0 * k, 66.0 * k, 404.0 * k, 38.0 * k), condition, 32.0 * k, PrestigeView.INK)
	PrestigeView.put_label(panel, Rect2(192.0 * k, 108.0 * k, 122.0 * k, 74.0 * k), TAKES_WORD, 31.0 * k, CasinoStyle.CARD_MALUS)
	PrestigeView.put_label(panel, Rect2(318.0 * k, 108.0 * k, 404.0 * k, 74.0 * k), takes_text(_offer, card), 35.0 * k,
		RAISE_TINT if String(card.get("takes", "")) == "" else PrestigeView.INK, HORIZONTAL_ALIGNMENT_LEFT, true)
	return panel

func _build_block_page(plan: Dictionary, k: float) -> void:
	_build_card(plan["chosen"], cards()[_asking], k)
	ask_label = PrestigeView.put_label(_page, plan["ask"], BLOCK_ASK, 40.0 * k, PrestigeView.INK, HORIZONTAL_ALIGNMENT_CENTER)
	for i in GameRun.BLOCK_COUNT:
		var button := PrestigeView.put_button(_page, plan["blocks"][i], str(i + 1), 76.0 * k, HubView.STEEL)
		button.disabled = i >= _blocks.size() or not bool(_blocks[i])
		button.pressed.connect(_choose_block.bind(i))
		block_buttons.append(button)
	warning_label = PrestigeView.put_label(_page, plan["warning"], BLOCK_WARNING, 34.0 * k, CasinoStyle.CARD_MALUS, HORIZONTAL_ALIGNMENT_CENTER, true)
	back_button = PrestigeView.put_button(_page, plan["back"], "ZURÜCK", 34.0 * k, HubView.STEEL)
	back_button.pressed.connect(back)
	confirm_button = PrestigeView.put_button(_page, plan["confirm"], "BLOCK HERGEBEN", 38.0 * k, CasinoStyle.RED, true)
	confirm_button.disabled = true
	confirm_button.pressed.connect(func() -> void: picked.emit(_asking, _block))

func _take(i: int) -> void:
	if not bool(cards()[i].get("needs_block", false)):
		picked.emit(i, -1)
		return
	_asking = i
	_build()

func _choose_block(i: int) -> void:
	_block = i
	for b in block_buttons.size():
		HubView.style_steel_button(block_buttons[b], CasinoStyle.GOLD if b == i else HubView.STEEL, block_buttons[b].size.y / 9.0, b == i)
	confirm_button.text = "BLOCK %d HERGEBEN" % (i + 1)
	confirm_button.disabled = false

# --- Der Zeiger ----------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and is_visible_in_tree():
		point_at((make_input_local(event) as InputEventMouse).position)

## Zeiger in eigenen Pixeln: die Karte darunter erklärt sich in einem Satz.
func point_at(at: Vector2) -> void:
	var hit := -1
	for i in _cards.size():
		if Rect2(_cards[i].position, _cards[i].size).has_point(at):
			hit = i
	if hit == hovered:
		return
	hovered = hit
	for i in _cards.size():
		PrestigeView.style_panel(_cards[i], PrestigeView.RIM_HOVER if i == hit else PrestigeView.RIM, size.x / DRAW.x)
	PrestigeView.write(hint_label, card_hint(_offer, cards()[hit]) if hit >= 0 else "")
