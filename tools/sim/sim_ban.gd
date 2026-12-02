extends RefCounted
## Ablation: sperrt Dinge aus dem Lauf. Eine Sperre heißt "art:id" wie im Protokoll
## (charm:top_hat, soul:argon, module:relay, clause:quota_shock, card:number:t1,
## card_pack:rune:q0, dice_pack:normal:q0, module_pack:grade0, secret:powerbank).
## Gefiltert wird NACH dem Würfeln des Spiels; ersetzt wird nur, wo eine Sperre trifft -
## ein Lauf ohne Treffer zieht darum exakt dieselben Zufallszahlen wie ohne Sperre.

const KINDS := ["charm", "soul", "module", "clause", "card", "card_pack", "dice_pack",
	"module_pack", "secret"]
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
		"boss_soul", "forced_die":
			out.append("soul:" + id)
		"secret":
			var parts := id.split(":", true, 1)
			if parts.size() == 2 and parts[0] == GameRun.KIND_CHARM:
				out.append("charm:" + parts[1])
			elif parts.size() == 2 and parts[0] == GameRun.KIND_DIE:
				out.append("soul:" + parts[1])
			elif parts.size() == 2 and parts[0] == GameRun.KIND_PART:
				out.append("module:" + parts[1])
			elif id != GameRun.KIND_PROJECTOR and id != GameRun.KIND_POWERBANK:
				out.append("card:" + id)
	return out

func _hit(what: String) -> void:
	hits[what] = int(hits.get(what, 0)) + 1

# --- Deals -------------------------------------------------------------------------

## Auslage mit gesperrter Klausel oder Seele: ganz neu würfeln (bedingte Verteilung);
## reißt das Netz, fallen gesperrte Karten bzw. Klauseln heraus.
func filter_deals(sim) -> void:
	var run: GameRun = sim.run
	if not _deals_banned(run):
		return
	for _i in RETRIES:
		_hit("deal_reroll")
		run.roll_route_offers()
		if not _deals_banned(run):
			return
	for i in range(run.route_offers.size() - 1, -1, -1):
		if run.route_offers.size() > 1 and _card_banned(run.route_offers[i]):
			_hit("deal_dropped")
			run.route_offers.remove_at(i)
	for card: Dictionary in run.route_offers:
		for side in [GameRun.CARD_BONUS, GameRun.CARD_MALUS]:
			var kept: Array[String] = []
			for clause_id in card.get(side, []):
				if is_banned("clause", clause_id):
					_hit("clause_stripped")
				else:
					kept.append(clause_id)
			card[side] = kept

func _deals_banned(run: GameRun) -> bool:
	for card: Dictionary in run.route_offers:
		if _card_banned(card):
			return true
	return false

func _card_banned(card: Dictionary) -> bool:
	for side in [GameRun.CARD_BONUS, GameRun.CARD_MALUS]:
		for clause_id in card.get(side, []):
			if is_banned("clause", String(clause_id)):
				return true
	var soul := String(card.get(GameRun.CARD_SOUL, ""))
	return soul != "" and is_banned("boss_soul", soul)

# --- Laden -------------------------------------------------------------------------

## Gesperrter Charm: der Platz zieht gewichtet aus dem übrigen Topf nach (ohne den
## Raritäts-Schub der Auslage), leerer Topf = der Platz fällt weg. Gesperrtes Paket:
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
			spread.charm_options[i] = Charm.pick_weighted(pool, run.owned_charm_ids(), {})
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
	for charm in Charm.offerable(Charm.all(), run.owned_essence_ids(), run.charm_offer_features()):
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
	if option is DieDefinition:
		return is_banned("soul", sim._soul_id(option))
	if option is Pack:
		return is_banned("card", sim._card_id(option))
	return false

func _roll_option(run: GameRun, choice: PackChoice, old):
	if old is DieDefinition:
		var dice_pack := choice.pack as DicePack
		return DiceOffer.roll_pack_die(dice_pack.sort, run.shop_tier(), run.charm_ids(),
			run.owned_essence_ids(), run.shop_soul_rule(), run.pack_luck(dice_pack))
	var card_pack := choice.pack as CardPack
	if card_pack == null:
		return null
	return CardPack._roll_card(card_pack.sort, (old as Pack).tier, run.shop_multiplier_chance(), null)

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
