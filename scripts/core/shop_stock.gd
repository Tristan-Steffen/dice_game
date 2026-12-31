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
	## AUSBAUTEN (CharmWay), die in diesem Besuch schon auslagen: in ihm kommen sie nicht wieder.
	var shown_ways: Array[String] = []
	## Plätze, deren Ausbau seinen Charm verlor; sie gelten als verkauft.
	var lapsed: Array[int] = []
	## Plätze, deren Ware der Spieler ignoriert hat; auch sie gelten als verkauft.
	var ignored: Array[int] = []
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
## keep = das stehende Regal: was darin gehalten liegt, bleibt auf seinem Platz. same_visit = NACHSCHUB, kein neuer Besuch.
static func roll(run: GameRun, keep: Spread = null, same_visit := false) -> Spread:
	var spread := Spread.new()
	# Besitz SPERRT: was im Dock steht, liegt nicht noch einmal aus; Essenz-Charms
	# nur, wenn ihre Essenz im Pool steckt.
	var owned := run.owned_charm_ids()
	var offered := run.offerable_charms()
	var available := without_owned(offered, owned)
	var odds := run.shop_odds()
	var charm_slots := run.shop_charm_slots()
	var held := held_charms(run, keep)
	lay_promised_charms(run, held, offered)
	var placed := held.duplicate()
	if keep == null and run.stage == null:
		lay_regulars(run, placed, offered)
	var fresh := available.filter(func(charm: Charm) -> bool: return not _lies(placed, charm.id))
	available.assign(fresh)
	if same_visit and keep != null:
		spread.shown_ways = keep.shown_ways.duplicate()
	var way_open := true
	for charm: Charm in placed.values():
		way_open = way_open and charm.way == ""
		_note_way(run, spread, charm)
	while spread.charm_options.size() < charm_slots and not available.is_empty():
		var tier := pick_tier(available, odds)
		var pick: Charm = null
		# Unter Gehaltenem würfelt der Platz nur mit, damit die Folge der Züge gleich bleibt.
		if way_open and not placed.has(spread.charm_options.size()):
			pick = roll_way(run, tier, spread)
		if pick != null:
			way_open = false
			_note_way(run, spread, pick)
			available.assign(available.filter(func(charm: Charm) -> bool: return charm.id != pick.id))
		else:
			pick = pick_of_tier(available, tier, run.paths)
			available.erase(pick)
		tag_price(pick)
		spread.charm_options.append(pick)
	spread.charm_bought.resize(spread.charm_options.size())
	spread.charm_bought.fill(false)
	spread.charm_held.resize(spread.charm_options.size())
	spread.charm_held.fill(false)
	for i: int in placed:
		if i < spread.charm_options.size():
			spread.charm_options[i] = placed[i]
			spread.charm_held[i] = held.has(i)
		else:
			spread.charm_options.append(placed[i])
			spread.charm_bought.append(false)
			spread.charm_held.append(held.has(i))

	# Jeder Paket-Platz würfelt ein Paket SEINER Bahn.
	for seat in run.shop_pack_places():
		spread.packs.append(roll_pack(run, GameRun.shop_pack_kind_for(seat)))
	spread.pack_bought.resize(spread.packs.size())
	spread.pack_bought.fill(false)
	# Der einzelne Sonderposten ERSETZT das Paket der zweiten Bahn.
	var extra := GameRun.SHOP_PACK_LANES.find(GameRun.LANE_EXTRA)
	if extra < spread.packs.size() and randf() < run.shop_special_chance():
		spread.packs[extra] = run.lift_pack(Pack.roll_special_pack(odds))
		tag_price(spread.packs[extra])
	spread.pack_held.resize(spread.packs.size())
	spread.pack_held.fill(false)
	if keep != null:
		for seat in mini(spread.packs.size(), keep.packs.size()):
			if is_held(keep.pack_held, seat) and not keep.pack_bought[seat]:
				spread.packs[seat] = keep.packs[seat]
				spread.pack_held[seat] = true
	lay_promised_pack(run, spread, GameRun.LANE_SOULS, ItemPath.ESSENCE)
	lay_promised_pack(run, spread, GameRun.LANE_MODULES, ItemPath.PART)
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

## Die gehaltenen, noch käuflichen Charms (Platz -> Charm); inzwischen besessene fallen weg, ein Ausbau ohne seinen Charm auch.
static func held_charms(run: GameRun, keep: Spread) -> Dictionary:
	var out := {}
	if keep == null:
		return out
	var owned := run.owned_charm_ids()
	for i in keep.charm_options.size():
		var charm := keep.charm_options[i]
		var stays := run.way_target(charm) >= 0 if charm.way != "" else not owned.has(charm.id)
		if is_held(keep.charm_held, i) and not keep.charm_bought[i] and stays:
			out[i] = charm
	return out

# --- Ausbau eigener Charms (CharmWay, docs/plan_charm_ausbau_laden.md, 1.2) ---

## Paßt eine Richtung zur gewürfelten Seltenheit, liegt sie so oft anstelle eines gewöhnlichen Charms. [U]
const WAY_CHANCE := 0.2
## VERSUCH: so oft liegt ein noch nicht besessener Charm mit Ausbau im Lostopf; fällt weg, sobald alle Charms einen haben.
const TRIAL_PULL := 3

## Die Richtungen dieser Seltenheit, die ein eigener Charm noch nehmen kann.
static func open_ways(run: GameRun, tier: int) -> Array[String]:
	var out: Array[String] = []
	for charm in run.owned_charms:
		if charm.way != "":
			continue
		for way in CharmWay.of(charm.id):
			if int(StageRewards.CHARM_TIERS[CharmWay.rarity_of(way)]) == tier and not out.has(way) and not run.ignored.has(way):
				out.append(way)
	return out

## Der Ausbau für einen Platz, der tier gewürfelt hat (null = ein gewöhnlicher Charm). Der Zufall wird nur gefragt, wenn einer paßt.
static func roll_way(run: GameRun, tier: int, spread: Spread) -> Charm:
	var ways := open_ways(run, tier).filter(func(way: String) -> bool:
		return not spread.shown_ways.has(way) \
			and not spread.charm_options.any(func(charm: Charm) -> bool: return charm.id == CharmWay.base_of(way)))
	if ways.is_empty() or randf() >= WAY_CHANCE:
		return null
	return Charm.with_way(ways.pick_random())

## Legt eine Richtung auf den Platz seat, anstelle dessen, was dort liegt.
static func lay_way(run: GameRun, spread: Spread, seat: int, way: String) -> void:
	var offer := Charm.with_way(way)
	tag_price(offer)
	spread.charm_options[seat] = offer
	spread.charm_bought[seat] = false
	spread.charm_held[seat] = false
	spread.lapsed.erase(seat)
	spread.ignored.erase(seat)
	_note_way(run, spread, offer)

static func _note_way(run: GameRun, spread: Spread, charm: Charm) -> void:
	if charm.way == "":
		return
	if not spread.shown_ways.has(charm.way):
		spread.shown_ways.append(charm.way)
	run.note_way_seen(charm.way)

## Gilt dieses Angebot nicht mehr? Sein Charm ist fort oder trägt schon einen Ausbau (das gekaufte steckt selbst im Dock).
static func way_lapsed(run: GameRun, charm: Charm) -> bool:
	return charm.way != "" and run.way_target(charm) < 0 and not run.owned_charms.has(charm)

## Räumt verfallene Angebote, auch gesperrte: ihr Platz bleibt leer bis zum Nachschub. true = etwas ging.
static func drop_lapsed(run: GameRun, spread: Spread) -> bool:
	var fell := false
	for i in spread.charm_options.size():
		if spread.charm_bought[i] or not way_lapsed(run, spread.charm_options[i]):
			continue
		spread.charm_bought[i] = true
		if i < spread.charm_held.size():
			spread.charm_held[i] = false
		spread.lapsed.append(i)
		fell = true
	return fell

# --- Ignorieren ---

## Was beim Ignorieren gemerkt wird: beim Ausbau nur seine Richtung, sonst der Charm.
static func ignore_key(charm: Charm) -> String:
	return charm.way if charm.way != "" else charm.id

## Nimmt die Ware des Platzes für den ganzen Lauf aus Laden und Schwarzmarkt; ihr Platz bleibt bis zum Nachschub leer.
static func ignore(run: GameRun, spread: Spread, seat: int) -> bool:
	if seat < 0 or seat >= spread.charm_options.size() or spread.charm_bought[seat]:
		return false
	run.ignored.append(ignore_key(spread.charm_options[seat]))
	spread.ignored.append(seat)
	spread.charm_bought[seat] = true
	spread.charm_held[seat] = false
	return true

## Nimmt das zurück, solange der Platz noch leer steht. Wer den Charm inzwischen besitzt, findet dort nichts mehr.
static func unignore(run: GameRun, spread: Spread, seat: int) -> bool:
	if not spread.ignored.has(seat):
		return false
	var charm := spread.charm_options[seat]
	spread.ignored.erase(seat)
	run.ignored.erase(ignore_key(charm))
	if charm.way == "" and run.owned_charm_ids().has(charm.id):
		spread.lapsed.append(seat)
		return true
	spread.charm_bought[seat] = false
	drop_lapsed(run, spread)
	return true

# --- Zusage und Stammplatz (docs/plan_aufwertungskarten_prestige.md, 1.4 und 2.2) ---

## So viele zugesagte Charms liegen höchstens zugleich aus.
const PROMISED_CHARMS := 2

static func _lies(placed: Dictionary, charm_id: String) -> bool:
	return placed.values().any(func(charm: Charm) -> bool: return charm.id == charm_id)

## Der erste freie Charm-Platz (-1 = keiner).
static func _free_seat(run: GameRun, placed: Dictionary) -> int:
	for i in run.shop_charm_slots():
		if not placed.has(i):
			return i
	return -1

## Legt offene ZUSAGEN auf die ersten freien Plätze von held (Platz -> Charm): sie liegen gesperrt, jede im Lauf nur einmal.
static func lay_promised_charms(run: GameRun, held: Dictionary, offered: Array[Charm]) -> void:
	var lying := held.values().filter(func(charm: Charm) -> bool: return run.promises_laid.has(ItemPath.charm(charm.id))).size()
	var owned := run.owned_charm_ids()
	for key in run.open_promises(ItemPath.CHARM):
		var seat := _free_seat(run, held)
		if seat < 0 or lying >= PROMISED_CHARMS:
			return
		for charm in offered:
			if ItemPath.charm(charm.id) == key and not owned.has(charm.id) and not _lies(held, charm.id):
				tag_price(charm)
				held[seat] = charm
				run.promises_laid.append(key)
				lying += 1

## STAMMPLATZ: ausgebaute Charms ohne Zusage, nicht gesperrt.
static func lay_regulars(run: GameRun, placed: Dictionary, offered: Array[Charm]) -> void:
	var owned := run.owned_charm_ids()
	var pool := offered.filter(func(charm: Charm) -> bool:
		var key := ItemPath.charm(charm.id)
		return ItemPath.step_in(run.paths, key) > 0 and not run.promised.has(key) and not owned.has(charm.id))
	for n in run.perk(Upgrade.REGULARS):
		var seat := _free_seat(run, placed)
		if seat < 0 or pool.is_empty():
			return
		var charm: Charm = pool.pick_random()
		pool.erase(charm)
		tag_price(charm)
		placed[seat] = charm

## Die nächste offene Zusage dieser Art in einem gesperrten Paket ihrer Bahn; solange dort Gesperrtes liegt, wartet sie.
static func lay_promised_pack(run: GameRun, spread: Spread, lane: int, kind: String) -> void:
	var seat := GameRun.SHOP_PACK_LANES.find(lane)
	if seat >= spread.packs.size() or spread.pack_held[seat]:
		return
	for key in run.open_promises(kind):
		var pack := _promised_pack(run, ItemPath.id_of(key), lane)
		if pack != null:
			tag_price(pack)
			spread.packs[seat] = pack
			spread.pack_held[seat] = true
			run.promises_laid.append(key)
			return

## Ein Paket in der Seltenheit des Dings, das es sicher enthält (null = gibt es gerade nicht zu kaufen).
static func _promised_pack(run: GameRun, id: String, lane: int) -> Resource:
	if lane == GameRun.LANE_MODULES:
		var part := ComboPart.make(id)
		if part == null or part.secret:
			return null
		var modules := ModulePack.make(maxi(ModulePack.rank_of(part), pack_floor(run)))
		modules.sure = id
		return modules
	for essence in Essence.tradeable():
		if essence.id == id and not (essence.unique and run.owned_essence_ids().has(id)):
			var souls := CardPack.make(CardPack.SORT_SOUL, maxi(int(essence.rarity), pack_floor(run)))
			souls.sure = id
			return souls
	return null

## ERÖFFNUNGSPAKET, zweiter Schritt: so selten sind die Pakete des Eröffnungsladens mindestens.
static func pack_floor(run: GameRun) -> int:
	return Pack.RARITY_UNCOMMON if run.stage == null and run.perk(Upgrade.OPENING_PACK) >= 2 else Pack.RARITY_COMMON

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
	var odds := run.shop_odds(pack_floor(run))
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

## Erst die Seltenheit, dann ein Charm aus ihrem Lostopf.
static func pick_charm(pool: Array[Charm], odds: Dictionary, paths := {}) -> Charm:
	return pick_of_tier(pool, pick_tier(pool, odds), paths)

static func _tier_of(charm: Charm) -> int:
	return int(StageRewards.CHARM_TIERS.get(charm.rarity, 0))

## Die Seltenheit nach odds, nur eine, die pool noch hat; ein Ausbau allein öffnet keine.
static func pick_tier(pool: Array[Charm], odds: Dictionary) -> int:
	var tiers: Array[int] = []
	for charm in pool:
		if not tiers.has(_tier_of(charm)):
			tiers.append(_tier_of(charm))
	return Pack.pick_rarity(odds, tiers)

static func pick_of_tier(pool: Array[Charm], tier: int, paths := {}) -> Charm:
	return charm_pot(pool, tier, paths).pick_random()

## Der Lostopf einer Seltenheit: Ausgebautes liegt PULL-mal darin, sonst was einen Ausbau hat TRIAL_PULL-mal, nie beides.
static func charm_pot(pool: Array[Charm], tier: int, paths := {}) -> Array:
	var ours := pool.filter(func(charm: Charm) -> bool: return _tier_of(charm) == tier)
	var pot := CardPack.pulled(ours, ItemPath.CHARM, paths)
	for charm: Charm in ours:
		if CharmWay.has(charm.id) and pot.count(charm) == 1:
			for n in TRIAL_PULL - 1:
				pot.append(charm)
	return pot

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
	if run.opening_free_pack:
		return 0
	if pack is ModulePack:
		return run.module_pack_shop_price(pack as ModulePack)
	return card_pack_price(run, pack)

## Tabellenpreis minus Schnäppchenjäger, danach der Ladenfaktor; auch die Sonder-Karte.
static func card_pack_price(run: GameRun, pack: Resource) -> int:
	return run.shop_price(CharmEffects.pack_price(int(pack.get("price")), "", run.charm_ids()))

static func charm_price(run: GameRun, charm: Charm) -> int:
	return run.shop_price(CharmEffects.charm_price(charm.price, run.charm_ids()))
