extends RefCounted
## Ablation: sperrt Dinge aus dem Lauf. Eine Sperre heißt "art:id" wie im Protokoll
## (charm:top_hat, soul:argon, module:relay, condition:narrow, expansion:backup, patch:diff, card:number:t1,
## card_pack:material:q0, soul_pack:soul:q0, module_pack:grade0, secret:powerbank).
## Gefiltert wird NACH dem Würfeln des Spiels; ersetzt wird nur, wo eine Sperre trifft -
## ein Lauf ohne Treffer zieht darum exakt dieselben Zufallszahlen wie ohne Sperre.

const KINDS := ["charm", "soul", "module", "condition", "card", "card_pack", "soul_pack",
	"module_pack", "secret", "expansion", "patch", "offer"]
## So oft wird nachgewürfelt, bevor ein Platz leer bleibt bzw. die Option fällt.
const RETRIES := 30

var keys := {}
## Zählt, wie oft eine Sperre traf und was dabei geschah (für das Protokoll).
var hits := {}

func _init(banned: Array) -> void:
	for entry in banned:
		keys[String(entry)] = true

static func invalid_entries(banned: Array) -> Array:
	var out := []
	for entry in banned:
		var parts := String(entry).split(":", true, 1)
		if parts.size() != 2 or parts[1] == "" or not KINDS.has(parts[0]):
			out.append(entry)
	return out

func active() -> bool:
	return not keys.is_empty()

## Ist das protokollierte Ding (art, id) gesperrt? Dieselbe Sache unter anderer Art zählt mit.
func is_banned(kind: String, id: String) -> bool:
	if keys.is_empty():
		return false
	for key in aliases(kind, id):
		if keys.has(key):
			return true
	return false

static func aliases(kind: String, id: String) -> Array:
	var out := [kind + ":" + id]
	match kind:
		"pot_soul":
			out.append("soul:" + id)
		"patch":
			out.append("patch:" + id.split(":")[0])
		"secret":
			var parts := id.split(":", true, 1)
			if parts.size() == 2 and parts[0] == GameRun.KIND_CHARM:
				out.append("charm:" + parts[1])
			elif parts.size() == 2 and parts[0] == GameRun.KIND_PART:
				out.append("module:" + parts[1])
			elif id != GameRun.KIND_PROJECTOR and id != GameRun.KIND_POWERBANK \
					and not id.begins_with(GameRun.KIND_SOUL_PACK):
				out.append("card:" + id)
	return out

func _hit(what: String) -> void:
	hits[what] = int(hits.get(what, 0)) + 1

# --- Regeln der Balken, Expansions, Patches ------------------------------------------------

## Gesperrte Regel auf der Mitte (geparkt, BarRule.ENABLED): neu würfeln wie das Spiel, sonst fällt sie weg.
func filter_rules(sim) -> void:
	var run: GameRun = sim.run
	var rules: Array = run.stage.bars[Stage.CENTER]["rules"]
	for i in range(rules.size() - 1, -1, -1):
		var tries := 0
		while rules[i] != null and is_banned("condition", (rules[i] as BarRule).id):
			tries += 1
			_hit("rule_reroll" if tries <= RETRIES else "rule_dropped")
			rules[i] = StageRewards.roll_rule(run, Stage.goal_index(run.stage.number)) if tries <= RETRIES else null
		if rules[i] == null:
			rules.remove_at(i)

## Gesperrte Expansion fällt aus der Wahl (bleibt eine übrig).
func filter_expansions(sim) -> void:
	var run: GameRun = sim.run
	if keys.is_empty():
		return
	for i in range(run.expansion_offers.size() - 1, -1, -1):
		if run.expansion_offers.size() > 1 and is_banned("expansion", run.expansion_offers[i]):
			_hit("expansion_dropped")
			run.expansion_offers.remove_at(i)

## Gesperrter Patch: der Platz des Feldes fällt weg.
func filter_patches(sim, spread) -> void:
	if keys.is_empty():
		return
	for i in range(spread.patches.size() - 1, -1, -1):
		if is_banned("patch", (spread.patches[i] as Patch).id):
			_hit("patch_dropped")
			spread.patches.remove_at(i)
			spread.patch_prices.remove_at(i)

## Karte mit gesperrter Essenz: sie fällt weg, ohne Karten auch das Angebot.
func filter_offer(sim) -> void:
	var run: GameRun = sim.run
	var cards: Array = run.offer["cards"]
	for i in range(cards.size() - 1, -1, -1):
		if is_banned("offer", String(cards[i]["id"])) or is_banned("soul", String(cards[i]["essence"])):
			_hit("offer_dropped")
			cards.remove_at(i)
	if cards.is_empty():
		run.decline_offer()

# --- Laden -------------------------------------------------------------------------

## Gesperrter Charm: der Platz zieht nach der Chancentafel aus dem übrigen Topf nach,
## leerer Topf = der Platz fällt weg. Gesperrtes Paket:
## dieselbe Art neu würfeln, sonst bleibt der Platz leer (wie verkauft).
func filter_spread(sim, spread) -> void:
	if keys.is_empty():
		return
	var run: GameRun = sim.run
	for i in range(spread.charm_options.size() - 1, -1, -1):
		var charm: Charm = spread.charm_options[i]
		if not is_banned("charm", charm.id):
			continue
		_hit("charm_replaced")
		var pool := _charm_pool(run, spread)
		if pool.is_empty():
			_hit("charm_dropped")
			spread.charm_options.remove_at(i)
			spread.charm_bought.remove_at(i)
		else:
			spread.charm_options[i] = ShopStock.pick_charm(pool, run.shop_odds())
	for i in spread.packs.size():
		var pack: Resource = spread.packs[i]
		if spread.pack_bought[i] or pack == null or not is_banned(sim._pack_kind(pack), sim._pack_id(pack)):
			continue
		var fresh: Resource = null
		for _t in RETRIES:
			_hit("pack_reroll")
			var candidate: Resource = Pack.roll_special_pack() if pack is Pack \
				else ShopStock.roll_pack(run, GameRun.pack_kind_of(pack))
			if not is_banned(sim._pack_kind(candidate), sim._pack_id(candidate)):
				fresh = candidate
				break
		if fresh == null:
			_hit("pack_emptied")
			spread.pack_bought[i] = true
		else:
			spread.packs[i] = fresh
			spread.pack_prices[i] = ShopStock.pack_price(run, fresh)

func _charm_pool(run: GameRun, spread) -> Array[Charm]:
	var pool: Array[Charm] = []
	var owned := run.owned_charm_ids()
	for charm in Charm.offerable(GameRun.unparked(Charm.all()), run.pool_essence_ids()):
		if owned.has(charm.id) or is_banned("charm", charm.id):
			continue
		var listed := false
		for other: Charm in spread.charm_options:
			listed = listed or other.id == charm.id
		if not listed:
			pool.append(charm)
	return pool

# --- Paket-Optionen ----------------------------------------------------------------

## Gesperrte Option (Karte bzw. Seele): neu würfeln mit den Regeln des Pakets, sonst fällt
## sie heraus und die Wahlen schrumpfen mit.
func filter_choice(sim, choice: PackChoice) -> void:
	if keys.is_empty():
		return
	var run: GameRun = sim.run
	for i in range(choice.options.size() - 1, -1, -1):
		var option = choice.options[i]
		if not _option_banned(sim, option):
			continue
		var fresh = null
		for _t in RETRIES:
			_hit("option_reroll")
			var candidate = _roll_option(run, choice, option)
			if candidate != null and not _option_banned(sim, candidate):
				fresh = candidate
				break
		if fresh == null:
			_hit("option_dropped")
			choice.options.remove_at(i)
		else:
			choice.options[i] = fresh
	choice.picks = mini(choice.picks, choice.options.size())

func _option_banned(sim, option) -> bool:
	if option is Pack and (option as Pack).targets_die():
		return is_banned("soul", (option as Pack).essence_id)
	if option is Pack:
		return is_banned("card", sim._card_id(option))
	return false

func _roll_option(run: GameRun, choice: PackChoice, old):
	var card_pack := choice.pack as CardPack
	if card_pack != null and card_pack.is_soul():
		var souls := DiceOffer.roll_soul_cards(card_pack, run.owned_essence_ids())
		return souls[0] if not souls.is_empty() else null
	if card_pack == null:
		return null
	if card_pack.sort == CardPack.SORT_SPECIAL:
		return Pack.roll_special_pack()
	return Pack.by_type(String(CardPack.SORT_TYPES[card_pack.sort]), (old as Pack).rarity)

# --- Module ------------------------------------------------------------------------

## Gesperrtes Paket-Modul: ein frisches aus demselben Beutel kommt dazu, das gesperrte
## wird verworfen (erst stecken, dann verwerfen - sonst fällt module_keeps auf 0).
func filter_pack_parts(sim, module_pack: ModulePack) -> void:
	if keys.is_empty():
		return
	var run: GameRun = sim.run
	for i in range(run.pending_parts.size() - 1, -1, -1):
		var part := run.pending_parts[i]
		if not part.from_pack or not is_banned("module", part.id):
			continue
		for _t in RETRIES:
			_hit("module_reroll")
			var fresh: Array[ComboPart] = ModulePack.roll_contents(module_pack, 1)
			if not fresh.is_empty() and not is_banned("module", fresh[0].id):
				run.stash_part(fresh[0], true)
				break
		_hit("module_discarded")
		run.discard_pending_part(i)

# --- Schwarzmarkt ------------------------------------------------------------------

## Gesperrte Ware: der Platz würfelt gratis neu (_secret_offer_for), sonst gilt er als verkauft.
func filter_secret(sim) -> void:
	if keys.is_empty():
		return
	var run: GameRun = sim.run
	for i in run.secret_stock.size():
		var offer: Dictionary = run.secret_stock[i]
		if bool(offer[GameRun.OFFER_SOLD]) or not is_banned("secret", sim._secret_id(offer)):
			continue
		var clean := false
		for _t in RETRIES:
			_hit("secret_reroll")
			run.secret_stock[i] = run._secret_offer_for(i)
			if not is_banned("secret", sim._secret_id(run.secret_stock[i])):
				clean = true
				break
		if not clean:
			_hit("secret_emptied")
			run.secret_stock[i][GameRun.OFFER_SOLD] = true
