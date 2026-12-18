class_name ShopStock
extends RefCounted

## Die Laden-Auslage als reine Regel: würfelt das Regal und nennt die Preise.
## ShopController zeigt sie nur; der Balance-Simulator ruft sie ohne Fenster.

## Ein bestücktes Regal: es steht, bis NACHSCHUB oder der nächste Besuch es ersetzt.
class Spread:
	extends RefCounted

	var charm_options: Array[Charm] = []
	var charm_bought: Array[bool] = []
	## Die vier PAKET-PLÄTZE in ihren Bahnen (GameRun.SHOP_PACK_LANES), index-treu:
	## CardPack (auch das Seelen-Paket), ModulePack oder die einzelne Sonder-Karte (Pack). Verkauft = Lücke.
	var packs: Array[Resource] = []
	var pack_prices: Array[int] = []
	var pack_bought: Array[bool] = []
	## Das Patch-Feld: drei Patches für die eigenen Expansions; ein Kauf leert es bis zum Nachschub.
	var patches: Array[Patch] = []
	var patch_prices: Array[int] = []
	var patch_sold := false

## Frisches Regal. Die Reihenfolge der Zufalls-Aufrufe ist Teil der Regel.
static func roll(run: GameRun) -> Spread:
	var spread := Spread.new()
	# Besitz SPERRT: was im Dock steht, liegt nicht noch einmal aus; Essenz-Charms
	# nur, wenn ihre Seele im Pool steckt.
	var owned := run.owned_charm_ids()
	var available := without_owned(
		Charm.offerable(Charm.all(), run.pool_essence_ids()), owned)
	var rarity_factors := {}
	var charm_slots := run.shop_charm_slots()
	var rarity_tier := run.shop_rarity_tier()
	# Raritäts-Schub: der erste Platz zieht einen Charm ab der Mindest-Rarität der Stufe.
	if rarity_tier >= 1 and charm_slots > 0:
		var premium := charms_at_least(available, rarity_tier)
		if not premium.is_empty():
			var top := Charm.pick_weighted(premium, owned, rarity_factors)
			spread.charm_options.append(top)
			available.erase(top)
	while spread.charm_options.size() < charm_slots and not available.is_empty():
		var pick := Charm.pick_weighted(available, owned, rarity_factors)
		spread.charm_options.append(pick)
		available.erase(pick)
	spread.charm_bought.resize(spread.charm_options.size())
	spread.charm_bought.fill(false)

	# Jeder Paket-Platz würfelt ein Paket SEINER Bahn.
	for seat in run.shop_pack_places():
		spread.packs.append(roll_pack(run, GameRun.shop_pack_kind_for(seat)))
	spread.pack_bought.resize(spread.packs.size())
	spread.pack_bought.fill(false)
	var card_seats: Array[int] = []
	for seat in spread.packs.size():
		if GameRun.shop_pack_kind_for(seat) == GameRun.LANE_CARDS:
			card_seats.append(seat)
	# Sonderposten ERSETZT einen zufälligen belegten KARTEN-Platz.
	if not card_seats.is_empty() and randf() < run.shop_special_chance():
		spread.packs[card_seats[randi_range(0, card_seats.size() - 1)]] = Pack.roll_special_pack()
	for pack in spread.packs:
		spread.pack_prices.append(pack_price(run, pack))
	# Zuletzt gewürfelt, damit gleiche Seeds ohne Expansion dasselbe Regal behalten.
	roll_patches(run, spread)
	return spread

## Würfelt das Patch-Feld (Nachschub und Auslage); ohne Expansion bleibt es leer, ohne Zufall.
static func roll_patches(run: GameRun, spread: Spread) -> void:
	spread.patches.clear()
	spread.patch_prices.clear()
	spread.patch_sold = false
	if run.rig.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = randi()
	spread.patches = run.rig.roll_patches(PATCH_FIELD, rng)
	for patch in spread.patches:
		spread.patch_prices.append(patch_price(run, patch))

## Plätze des Patch-Felds; die Wanne der Theke hat genau so viele (SecretShopView.PATCHES).
const PATCH_FIELD := 1

static func patch_price(run: GameRun, patch: Patch) -> int:
	return run.shop_price(patch.price())

## Kauft Patch index des Feldes; slot nennt bei voller Expansion den, der weicht.
static func buy_patch(run: GameRun, spread: Spread, index: int, slot := -1) -> bool:
	if spread.patch_sold or index < 0 or index >= spread.patches.size():
		return false
	if not run.buy_patch(spread.patches[index], spread.patch_prices[index], slot):
		return false
	spread.patch_sold = true
	return true

## Ein Paket der gewürfelten Art (GameRun.LANE_*).
static func roll_pack(run: GameRun, lane: int) -> Resource:
	match lane:
		GameRun.LANE_SOULS:
			return CardPack.make(CardPack.SORT_SOUL,
				CardPack._pick_index(run.shop_card_pack_quality_weights(), null))
		GameRun.LANE_MODULES:
			return ModulePack.roll_shop(null, run.shop_module_pack_grade_weights())
	var card_pack := CardPack.roll_shop(null, run.shop_card_pack_quality_weights())
	# Die vorderste Karte steht ab der Auslage fest: sie liegt sichtbar im Paket.
	card_pack.front_card()
	return card_pack

## Ohne besessene Archetypen; ein leeres Ergebnis fällt auf den vollen Topf zurück.
static func without_owned(pool: Array[Charm], owned: Array[String]) -> Array[Charm]:
	var out: Array[Charm] = []
	for charm in pool:
		if not owned.has(charm.id):
			out.append(charm)
	return out if not out.is_empty() else pool

## Ab der Rarität der Stufe; leer fällt es schrittweise zurück, nie unter "ungewöhnlich".
static func charms_at_least(pool: Array[Charm], tier: int) -> Array[Charm]:
	var min_rank := clampi(tier, 1, 3)
	while min_rank >= 1:
		var out: Array[Charm] = []
		for charm in pool:
			if charm_rank(charm) >= min_rank:
				out.append(charm)
		if not out.is_empty():
			return out
		min_rank -= 1
	return []

static func charm_rank(charm: Charm) -> int:
	match charm.rarity:
		Charm.RARITY_LEGENDARY: return 3
		Charm.RARITY_RARE: return 2
		Charm.RARITY_UNCOMMON: return 1
		_: return 0

## Der Preis eines Pakets je Art - dieselbe Quelle für Schild und Kauf.
static func pack_price(run: GameRun, pack: Resource) -> int:
	if pack is ModulePack:
		return run.module_pack_shop_price(pack as ModulePack)
	return card_pack_price(run, pack)

## Tabellenpreis minus Schnäppchenjäger, danach der Ladenfaktor; auch die Sonder-Karte.
static func card_pack_price(run: GameRun, pack: Resource) -> int:
	return run.shop_price(CharmEffects.pack_price(int(pack.get("price")), "", run.charm_ids()))

static func charm_price(run: GameRun, charm: Charm) -> int:
	return run.shop_price(CharmEffects.charm_price(charm.price, run.charm_ids()))
