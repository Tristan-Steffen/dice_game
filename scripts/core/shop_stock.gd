class_name ShopStock
extends RefCounted

## Die Laden-Auslage als reine Regel: würfelt das Regal und nennt die Preise.
## ShopController zeigt sie nur; der Balance-Simulator ruft sie ohne Fenster.

## Ein bestücktes Regal: es steht, bis NACHSCHUB oder der nächste Besuch es ersetzt.
class Spread:
	extends RefCounted

	var charm_options: Array[Charm] = []
	var charm_bought: Array[bool] = []
	## GEHALTENE Ware übersteht Nachschub und Besuche, bis sie gekauft oder losgelassen wird.
	var charm_held: Array[bool] = []
	## Die vier PAKET-PLÄTZE in ihren Bahnen (GameRun.SHOP_PACK_LANES), index-treu:
	## CardPack (auch das Essenz-Paket), ModulePack oder die einzelne Sonder-Karte (Pack). Verkauft = Lücke.
	var packs: Array[Resource] = []
	var pack_prices: Array[int] = []
	var pack_bought: Array[bool] = []
	var pack_held: Array[bool] = []
	## Das Patch-Feld: drei Patches für die eigenen Expansions; ein Kauf leert es bis zum Nachschub.
	var patches: Array[Patch] = []
	var patch_prices: Array[int] = []
	var patch_sold := false
	var patch_held := false

## Frisches Regal. Die Reihenfolge der Zufalls-Aufrufe ist Teil der Regel.
## keep = das stehende Regal: was darin gehalten liegt, bleibt auf seinem Platz.
static func roll(run: GameRun, keep: Spread = null) -> Spread:
	var spread := Spread.new()
	# Besitz SPERRT: was im Dock steht, liegt nicht noch einmal aus; Essenz-Charms
	# nur, wenn ihre Essenz im Pool steckt.
	var owned := run.owned_charm_ids()
	var available := without_owned(run.offerable_charms(), owned)
	var odds := run.shop_odds()
	var charm_slots := run.shop_charm_slots()
	var held := held_charms(run, keep)
	var fresh := available.filter(func(charm: Charm) -> bool:
		return not held.values().any(func(kept: Charm) -> bool: return kept.id == charm.id))
	available.assign(fresh)
	while spread.charm_options.size() < charm_slots and not available.is_empty():
		var pick := pick_charm(available, odds)
		tag_price(pick)
		spread.charm_options.append(pick)
		available.erase(pick)
	spread.charm_bought.resize(spread.charm_options.size())
	spread.charm_bought.fill(false)
	spread.charm_held.resize(spread.charm_options.size())
	spread.charm_held.fill(false)
	for i: int in held:
		if i < spread.charm_options.size():
			spread.charm_options[i] = held[i]
			spread.charm_held[i] = true
		else:
			spread.charm_options.append(held[i])
			spread.charm_bought.append(false)
			spread.charm_held.append(true)

	# Jeder Paket-Platz würfelt ein Paket SEINER Bahn.
	for seat in run.shop_pack_places():
		spread.packs.append(roll_pack(run, GameRun.shop_pack_kind_for(seat)))
	spread.pack_bought.resize(spread.packs.size())
	spread.pack_bought.fill(false)
	# Der einzelne Sonderposten ERSETZT das Paket der zweiten Bahn.
	var extra := GameRun.SHOP_PACK_LANES.find(GameRun.LANE_EXTRA)
	if extra < spread.packs.size() and randf() < run.shop_special_chance():
		spread.packs[extra] = Pack.roll_special_pack(odds)
		tag_price(spread.packs[extra])
	spread.pack_held.resize(spread.packs.size())
	spread.pack_held.fill(false)
	if keep != null:
		for seat in mini(spread.packs.size(), keep.packs.size()):
			if is_held(keep.pack_held, seat) and not keep.pack_bought[seat]:
				spread.packs[seat] = keep.packs[seat]
				spread.pack_held[seat] = true
	for pack in spread.packs:
		spread.pack_prices.append(pack_price(run, pack))
	# Zuletzt gewürfelt, damit gleiche Seeds ohne Expansion dasselbe Regal behalten.
	roll_patches(run, spread)
	if keep != null and keep.patch_held and not keep.patch_sold and not keep.patches.is_empty():
		spread.patches = keep.patches
		spread.patch_held = true
		spread.patch_prices.clear()
		for patch in spread.patches:
			spread.patch_prices.append(patch_price(run, patch))
	return spread

static func is_held(marks: Array[bool], index: int) -> bool:
	return index >= 0 and index < marks.size() and marks[index]

## Die gehaltenen, noch käuflichen Charms (Platz -> Charm); inzwischen besessene fallen weg.
static func held_charms(run: GameRun, keep: Spread) -> Dictionary:
	var out := {}
	if keep == null:
		return out
	var owned := run.owned_charm_ids()
	for i in keep.charm_options.size():
		if is_held(keep.charm_held, i) and not keep.charm_bought[i] and not owned.has(keep.charm_options[i].id):
			out[i] = keep.charm_options[i]
	return out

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
	spread.patch_held = false
	return true

## Ein Paket der gewürfelten Art (GameRun.LANE_*), Seltenheit nach der Chancentafel, mit eigenem Preis.
static func roll_pack(run: GameRun, lane: int) -> Resource:
	var odds := run.shop_odds()
	var pack: Resource
	match lane:
		GameRun.LANE_SOULS:
			pack = CardPack.roll_shop(CardPack.SORT_SOUL, odds)
		GameRun.LANE_MODULES:
			pack = ModulePack.roll_shop(odds)
		GameRun.LANE_EXTRA:
			pack = CardPack.roll_extra(odds)
		_:
			pack = CardPack.roll_shop(CardPack.SORT_NUMBER, odds)
	tag_price(pack)
	return pack

## Erst die Seltenheit nach odds (nur solche, die pool noch hat), dann jeder ihrer Charms gleich oft.
static func pick_charm(pool: Array[Charm], odds: Dictionary) -> Charm:
	var by_tier := {}
	for charm in pool:
		(by_tier.get_or_add(int(StageRewards.CHARM_TIERS.get(charm.rarity, 0)), []) as Array).append(charm)
	return (by_tier[Pack.pick_rarity(odds, by_tier.keys())] as Array).pick_random()

## So weit schwankt jeder Preis um seinen Tabellenwert.
const PRICE_SPREAD := 0.2

## Ein ganzer Preis im Rahmen, jeder gleich wahrscheinlich.
static func vary_price(base: int) -> int:
	if base <= 0:
		return base
	return randi_range(ceili(base * (1.0 - PRICE_SPREAD) - 0.0001), floori(base * (1.0 + PRICE_SPREAD) + 0.0001))

## Gibt dieser Ware ihren Preis; er bleibt an ihr, auch gesperrt. Ein Charm verkauft sich zur Hälfte davon.
static func tag_price(ware: Resource) -> void:
	if ware is CardPack or ware is ModulePack:
		ware.set("asked", vary_price(int(ware.get("price"))))
		return
	ware.set("price", vary_price(int(ware.get("price"))))
	if ware is Charm:
		(ware as Charm).sell_value = maxi(1, (ware as Charm).price / 2)

## Ohne besessene Archetypen; ein leeres Ergebnis fällt auf den vollen Topf zurück.
static func without_owned(pool: Array[Charm], owned: Array[String]) -> Array[Charm]:
	var out: Array[Charm] = []
	for charm in pool:
		if not owned.has(charm.id):
			out.append(charm)
	return out if not out.is_empty() else pool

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
