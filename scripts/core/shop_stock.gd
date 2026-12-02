class_name ShopStock
extends RefCounted

## Die Laden-Auslage als reine Regel: würfelt eine Doppelseite und nennt die Preise.
## ShopController zeigt sie nur; der Balance-Simulator ruft sie ohne Fenster.

## Eine aufgeschlagene Doppelseite: bleibt für den ganzen Besuch bestehen -
## Zurückblättern zeigt exakt diese Seite wieder.
class Spread:
	extends RefCounted

	var charm_options: Array[Charm] = []
	var charm_bought: Array[bool] = []
	## Die sechs PAKET-PLÄTZE, index-treu: CardPack, DicePack, ModulePack oder die
	## einzelne Sonder-Karte (Pack). Verkauft = Lücke.
	var packs: Array[Resource] = []
	var pack_prices: Array[int] = []
	var pack_bought: Array[bool] = []
	## Hat diese Seite schon einmal körperlich gelegen? Genau daran hängt der
	## Ankunfts-Grad: was noch nie da war, wird gewürfelt, nicht abgerufen.
	var presented := false

## Frische Doppelseite. Die Reihenfolge der Zufalls-Aufrufe ist Teil der Regel.
static func roll(run: GameRun) -> Spread:
	var spread := Spread.new()
	# Besitz SPERRT: was im Dock steht, liegt nicht noch einmal aus; Essenz-Charms
	# nur, wenn ihre Seele im Pool steckt.
	var owned := run.owned_charm_ids()
	var available := without_owned(
		Charm.offerable(Charm.all(), run.owned_essence_ids(), run.charm_offer_features()), owned)
	var common_only := run.shop_common_charms_only()
	if common_only:
		available = common_charms(available)
	var rarity_factors := {}
	var charm_slots := run.shop_charm_slots()
	var rarity_tier := 0 if common_only else run.shop_rarity_tier()
	# Raritäts-Schub: der erste Platz zieht einen Charm ab der Mindest-Rarität der Stufe.
	if rarity_tier >= 1 and charm_slots > 0:
		var premium := charms_at_least(available, rarity_tier)
		if not premium.is_empty():
			var top := Charm.pick_weighted(premium, owned, rarity_factors)
			spread.charm_options.append(top)
			available.erase(top)
	# Kennerblick: so viele Plätze tragen sicher einen legendären Charm.
	for i in mini(run.shop_guaranteed_legendaries(), charm_slots - spread.charm_options.size()):
		var legendary := charms_at_least(available, 3)
		if legendary.is_empty() or legendary[0].rarity != Charm.RARITY_LEGENDARY:
			break
		var gem := Charm.pick_weighted(legendary, owned, rarity_factors)
		spread.charm_options.append(gem)
		available.erase(gem)
	while spread.charm_options.size() < charm_slots and not available.is_empty():
		var pick := Charm.pick_weighted(available, owned, rarity_factors)
		spread.charm_options.append(pick)
		available.erase(pick)
	spread.charm_bought.resize(spread.charm_options.size())
	spread.charm_bought.fill(false)

	# Jeder Paket-Platz würfelt seine Art unabhängig.
	for i in run.shop_pack_places():
		spread.packs.append(roll_pack(run, GameRun.shop_pack_kind_for(randf())))
	spread.pack_bought.resize(spread.packs.size())
	spread.pack_bought.fill(false)
	# Leere Regale: die hinteren Plätze stehen leer - wie verkauft.
	var offered := mini(run.shop_packs_offered(), spread.packs.size())
	for i in range(offered, spread.packs.size()):
		spread.pack_bought[i] = true
	# Sonderposten ERSETZT einen zufälligen belegten Platz.
	if offered > 0 and randf() < run.shop_special_chance():
		spread.packs[randi_range(0, offered - 1)] = Pack.roll_special_pack()
	for pack in spread.packs:
		spread.pack_prices.append(pack_price(run, pack))
	return spread

## Ein Paket der gewürfelten Art (GameRun.LANE_*).
static func roll_pack(run: GameRun, lane: int) -> Resource:
	match lane:
		GameRun.LANE_DICE:
			return DicePack.roll_shop(null, run.shop_dice_pack_quality_weights())
		GameRun.LANE_MODULES:
			return ModulePack.roll_shop(null, run.shop_module_pack_grade_weights())
	var card_pack := CardPack.roll_shop(null, run.shop_card_pack_quality_weights())
	# Die vorderste Karte steht ab der Auslage fest: sie liegt sichtbar im Paket.
	card_pack.front_card(run.shop_multiplier_chance())
	return card_pack

## Ohne besessene Archetypen; ein leeres Ergebnis fällt auf den vollen Topf zurück.
static func without_owned(pool: Array[Charm], owned: Array[String]) -> Array[Charm]:
	var out: Array[Charm] = []
	for charm in pool:
		if not owned.has(charm.id):
			out.append(charm)
	return out if not out.is_empty() else pool

## Nur die gewöhnlichen Charms (Ladenhüter); ein leerer Topf fällt auf den vollen zurück.
static func common_charms(pool: Array[Charm]) -> Array[Charm]:
	var out: Array[Charm] = []
	for charm in pool:
		if charm.rarity == Charm.RARITY_COMMON:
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
	if pack is DicePack:
		return dice_pack_price(run, pack as DicePack)
	if pack is ModulePack:
		return run.module_pack_shop_price(pack as ModulePack)
	return card_pack_price(run, pack)

## Tabellenpreis minus Schnäppchenjäger, danach Inflation/Skonto; auch die Sonder-Karte.
static func card_pack_price(run: GameRun, pack: Resource) -> int:
	return run.shop_price(CharmEffects.pack_price(int(pack.get("price")), "", run.charm_ids()))

## Schnäppchenjäger, dann die Würfel-Rabatte (Trickdieb, Mengenrabatt).
static func dice_pack_price(run: GameRun, dice_pack: DicePack) -> int:
	var ids := run.charm_ids()
	return run.shop_price(CharmEffects.die_price(
		CharmEffects.pack_price(dice_pack.price, "", ids), ids))

## Der Hausgutschein schenkt den ERSTEN Charm des Blocks.
static func charm_price(run: GameRun, charm: Charm) -> int:
	if run.charm_is_free():
		return 0
	return run.shop_price(CharmEffects.charm_price(charm.price, run.charm_ids()))
