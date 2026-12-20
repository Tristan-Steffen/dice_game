class_name PotBundle
extends RefCounted
## Die drei Bündel nach dem Boss-Sieg (docs/plan_topf_buendel.md): Kasse, Ware, Hauptgewinn.
## Rein; gewürfelt wird beim Boss-Sieg, das gezeigte Stück ist das gebuchte.

## Wert je $ und je Energie (×4 seit den Gems, docs/plan_gems.md); Ware kostet Ladenpreis × POINTS_PER_DOLLAR × WARE_DISCOUNT. [U]
const POINTS_PER_DOLLAR := 12
const ENERGY_POINTS := 24
const WARE_DISCOUNT := 0.75
## Anteil der Kasse in Energie, soweit die Bank sie faßt. [V]
const CASH_ENERGY_SHARE := 0.3
## Sichert nur die Schleife der Ware.
const GOODS_GUARD := 64
const EPS := 0.000001

const CASH := "cash"
const GOODS := "goods"
const JACKPOT := "jackpot"
const NAMES := {CASH: "Kasse", GOODS: "Ware", JACKPOT: "Hauptgewinn"}

const ITEM_MONEY := "money"
const ITEM_ENERGY := "energy"
const ITEM_STAMP := "stamp"
const ITEM_PART := "part"
const ITEM_SOUL := "soul"
const ITEM_CHARM := "charm"

const STAMP_TYPES: Array[String] = [Pack.TYPE_NUMBER, Pack.TYPE_MATERIAL, Pack.TYPE_DICE_MOD]
## Lose Stempel sind höchstens Groß (Pack.loose_tier).
const STAMP_TIERS: Array[int] = [Pack.TIER_GROSS, Pack.TIER_NORMAL]
const PART_RARITIES: Array[String] = [ComboPart.RARITY_LEGENDARY, ComboPart.RARITY_EPIC,
	ComboPart.RARITY_RARE, ComboPart.RARITY_COMMON]

# --- Preise ---

static func ware_points(shop_price: int) -> int:
	return ceili(float(shop_price) * float(POINTS_PER_DOLLAR) * WARE_DISCOUNT - EPS)

static func stamp_points(pack_type: String, pack_tier: int) -> int:
	return ware_points(Pack.tier_price(Pack.type_price(pack_type), pack_tier))

static func part_points(part: ComboPart) -> int:
	return ware_points(part.price)

static func soul_points(rarity: int) -> int:
	return ware_points(int(Pack.ESSENCE_CARD_PRICES.get(rarity, 0)))

static func charm_points(charm: Charm) -> int:
	return ware_points(charm.price)

## Preis eines Stücks Ware in Wert-Punkten.
static func item_points(item: Dictionary) -> int:
	match String(item.get("kind", "")):
		ITEM_STAMP, ITEM_SOUL:
			return ware_points((item["pack"] as Pack).price)
		ITEM_PART:
			return part_points(item["part"] as ComboPart)
		ITEM_CHARM:
			return charm_points(item["charm"] as Charm)
		ITEM_ENERGY:
			return int(item["amount"]) * ENERGY_POINTS
		ITEM_MONEY:
			return int(item["amount"]) * POINTS_PER_DOLLAR
	return 0

## Das billigste Stück Ware; darunter gibt es keine Wahl.
static func cheapest_ware() -> int:
	var low := 1 << 30
	for pack_type in STAMP_TYPES:
		for pack_tier in STAMP_TIERS:
			low = mini(low, stamp_points(pack_type, pack_tier))
	for part in ComboPart.pool(false):
		low = mini(low, part_points(part))
	return low

# --- Würfeln ---

## Bis zu drei Bündel für value Wert-Punkte: [Kasse, Ware, Hauptgewinn]; unter dem billigsten
## Stück Ware nur die Kasse. Nie zwei gleiche; nie mehr Module, als Steckplätze frei sind.
static func roll(run: GameRun, value: int, rng: RandomNumberGenerator = null) -> Array[Dictionary]:
	var space := maxi(0, run.energy_cap() - run.energy) if run != null else 0
	var owned: Array[String] = run.owned_essence_ids() if run != null else ([] as Array[String])
	var room := part_room(run)
	value = maxi(value, 0)
	var out: Array[Dictionary] = [cash(value, space)]
	if value < cheapest_ware():
		return out
	var goods := goods_bundle(value, rng, room)
	out.append(goods)
	var charm_room := maxi(0, run.charm_capacity() - run.owned_charms.size()) if run != null else -1
	var charm_pool := Charm.offerable(Charm.all(), run.pool_essence_ids() if run != null else ([] as Array[String]))
	var held: Array[String] = []
	if run != null:
		for charm in run.owned_charms:
			held.append(charm.id)
	var jackpot := jackpot_bundle(value, owned, rng, room, charm_room, charm_pool, held)
	if signature(jackpot) == signature(goods):
		jackpot = _energy_heavy(jackpot, value, space)
	if signature(jackpot) != signature(goods):
		out.append(jackpot)
	return out

## Freie Steckplätze ohne die schon wartenden Module (-1 = ohne Lauf: unbegrenzt).
static func part_room(run: GameRun) -> int:
	if run == null:
		return -1
	return maxi(0, run.free_socket_count() - run.pending_parts.size())

## Kasse: etwa 70 % Geld, 30 % Energie (nur, soweit space reicht).
static func cash(value: int, space: int) -> Dictionary:
	var energy := mini(floori(float(value) * CASH_ENERGY_SHARE / float(ENERGY_POINTS) + EPS), maxi(space, 0))
	var items: Array[Dictionary] = []
	_add_cash(items, value - energy * ENERGY_POINTS, energy)
	return _bundle(CASH, items)

## Ware: Stempel und Module im Wechsel, jedes Stück gewichtet unter den bezahlbaren; Module höchstens
## room (-1 = unbegrenzt), der Rest als Geld.
static func goods_bundle(value: int, rng: RandomNumberGenerator = null, room := -1) -> Dictionary:
	var items: Array[Dictionary] = []
	var rest := value
	var stamp_turn := true
	for i in GOODS_GUARD:
		var part_ok := room != 0
		var piece := pick_stamp(rest, rng) if stamp_turn or not part_ok else pick_part(rest, rng)
		if piece.is_empty() and part_ok:
			piece = pick_part(rest, rng) if stamp_turn else pick_stamp(rest, rng)
		if piece.is_empty():
			break
		if String(piece["kind"]) == ITEM_PART and room > 0:
			room -= 1
		items.append(piece)
		rest -= item_points(piece)
		stamp_turn = not stamp_turn
	_add_cash(items, rest, 0)
	return _bundle(GOODS, items)

## Hauptgewinn: legendäre Seelen und Charms im Wechsel, so viele das Budget trägt (keine doppelt,
## Charms nur in freie Projektoren), der Rest als Geld. Reicht es für keines, die beste bezahlbare Seele
## oder der beste Charm, sonst das teuerste Stück Ware (ein Modul nur mit freiem Steckplatz).
static func jackpot_bundle(value: int, owned: Array[String], rng: RandomNumberGenerator = null,
		room := -1, charm_room := -1, charm_pool: Array[Charm] = [], held: Array[String] = []) -> Dictionary:
	if charm_pool.is_empty():
		charm_pool = Charm.offerable(Charm.all(), [] as Array[String])
	var items: Array[Dictionary] = []
	var rest := value
	var taken: Array[String] = owned.duplicate()
	var charms_left := charm_room
	var soul_turn := true
	for i in GOODS_GUARD:
		var soul := _jackpot_soul(rest, taken, Essence.Rarity.LEGENDARY, rng)
		var charm := _jackpot_charm(rest, held, charms_left, charm_pool, Charm.RARITY_LEGENDARY, rng)
		var piece := soul if soul_turn or charm.is_empty() else charm
		if piece.is_empty():
			piece = charm
		if piece.is_empty():
			break
		if String(piece["kind"]) == ITEM_SOUL:
			taken.append((piece["pack"] as Pack).essence_id)
		else:
			held.append((piece["charm"] as Charm).id)
			charms_left -= 1
		items.append(piece)
		rest -= item_points(piece)
		soul_turn = not soul_turn
	if items.is_empty():
		var piece := {}
		for rarity in range(int(Essence.Rarity.EPIC), int(Essence.Rarity.COMMON) - 1, -1):
			piece = _jackpot_soul(value, taken, rarity, rng)
			if not piece.is_empty():
				break
		for rarity: String in [Charm.RARITY_RARE, Charm.RARITY_UNCOMMON, Charm.RARITY_COMMON]:
			var charm := _jackpot_charm(value, held, charms_left, charm_pool, rarity, rng)
			if not charm.is_empty() and (piece.is_empty() or item_points(charm) > item_points(piece)):
				piece = charm
				break
		if piece.is_empty():
			var stamp := pick_stamp(value, rng, true)
			var part := pick_part(value, rng, true) if room != 0 else {}
			piece = stamp
			if not part.is_empty() and (stamp.is_empty() or item_points(part) > item_points(stamp)):
				piece = part
		if not piece.is_empty():
			items.append(piece)
			rest -= item_points(piece)
	_add_cash(items, rest, 0)
	return _bundle(JACKPOT, items)

## Eine bezahlbare Seelen-Karte genau dieser Rarität, die noch nicht genommen ist ({} = keine).
static func _jackpot_soul(budget: int, taken: Array[String], rarity: int, rng: RandomNumberGenerator) -> Dictionary:
	if soul_points(rarity) > budget:
		return {}
	var pool: Array[String] = []
	for essence in Essence.tradeable():
		if int(essence.rarity) == rarity and not taken.has(essence.id):
			pool.append(essence.id)
	if pool.is_empty():
		return {}
	var pick := (rng.randi_range(0, pool.size() - 1) if rng != null else randi_range(0, pool.size() - 1))
	return {"kind": ITEM_SOUL, "pack": Pack.essence_card(pool[pick])}

## Ein bezahlbarer Charm genau dieser Rarität, den der Spieler nicht hält ({} = keiner oder kein Projektor frei).
static func _jackpot_charm(budget: int, held: Array[String], room: int, pool: Array[Charm], rarity: String,
		rng: RandomNumberGenerator) -> Dictionary:
	if room == 0:
		return {}
	var fits: Array[Charm] = []
	for charm in pool:
		if charm.rarity == rarity and not held.has(charm.id) and charm_points(charm) <= budget:
			fits.append(charm)
	if fits.is_empty():
		return {}
	var pick := (rng.randi_range(0, fits.size() - 1) if rng != null else randi_range(0, fits.size() - 1))
	return {"kind": ITEM_CHARM, "charm": fits[pick]}

## Ein bezahlbarer Stempel ({} = keiner): die Größe nach Pack.TIER_WEIGHTS (für den Topf ungemessen),
## die Sorte nach Regal-Gewicht; top nimmt die größte.
static func pick_stamp(budget: int, rng: RandomNumberGenerator = null, top := false) -> Dictionary:
	var tiers: Array[int] = []
	var tier_total := 0.0
	for pack_tier in STAMP_TIERS:
		if not _stamp_types(budget, pack_tier).is_empty():
			tiers.append(pack_tier)
			tier_total += float(Pack.TIER_WEIGHTS[pack_tier])
	if tiers.is_empty():
		return {}
	var chosen_tier := tiers[0]
	if not top:
		var roll := (rng.randf() if rng != null else randf()) * tier_total
		for pack_tier in tiers:
			roll -= float(Pack.TIER_WEIGHTS[pack_tier])
			chosen_tier = pack_tier
			if roll <= 0.0:
				break
	var types := _stamp_types(budget, chosen_tier)
	var total := 0
	for pack_type in types:
		total += int(Pack.SHELF_WEIGHTS[pack_type])
	var pick := (rng.randi_range(0, total - 1) if rng != null else randi_range(0, total - 1))
	var chosen := types[0]
	for pack_type in types:
		pick -= int(Pack.SHELF_WEIGHTS[pack_type])
		if pick < 0:
			chosen = pack_type
			break
	var pack := _plain_stamp(chosen, rng)
	return {"kind": ITEM_STAMP, "pack": Pack.tiered(pack, chosen_tier, rng)}

static func _stamp_types(budget: int, pack_tier: int) -> Array[String]:
	var out: Array[String] = []
	for pack_type in STAMP_TYPES:
		if stamp_points(pack_type, pack_tier) <= budget:
			out.append(pack_type)
	return out

## Ein bezahlbares Laden-Modul ({} = keines), gewichtet nach Rarität über ALLE bezahlbaren;
## Wiederholungen bringt nur der Zufall. top nimmt nur die höchste Rarität.
static func pick_part(budget: int, rng: RandomNumberGenerator = null, top := false) -> Dictionary:
	var fits: Array[ComboPart] = []
	for part in ComboPart.pool(false):
		if part_points(part) <= budget:
			fits.append(part)
	if fits.is_empty():
		return {}
	if top:
		for rarity in PART_RARITIES:
			var tier: Array[ComboPart] = []
			for part in fits:
				if part.rarity == rarity:
					tier.append(part)
			if not tier.is_empty():
				fits = tier
				break
	return {"kind": ITEM_PART, "part": ComboPart.pick_weighted(fits, rng).instantiate()}

## Gleiche Zusammensetzung (Art und Preis je Stück, Geld, Energie) heißt gleiches Bündel.
static func signature(bundle: Dictionary) -> Array:
	var out: Array = []
	for item: Dictionary in bundle.get("items", []):
		out.append([String(item["kind"]), item_points(item)])
	return out

static func _energy_heavy(bundle: Dictionary, value: int, space: int) -> Dictionary:
	var items: Array[Dictionary] = []
	var rest := value
	for item: Dictionary in bundle["items"]:
		var kind := String(item["kind"])
		if kind != ITEM_MONEY and kind != ITEM_ENERGY:
			items.append(item)
			rest -= item_points(item)
	var energy := mini(rest / ENERGY_POINTS, maxi(space, 0))
	_add_cash(items, rest - energy * ENERGY_POINTS, energy)
	return _bundle(String(bundle["id"]), items)

static func _plain_stamp(pack_type: String, rng: RandomNumberGenerator) -> Pack:
	match pack_type:
		Pack.TYPE_MATERIAL:
			return Pack.material_pack(rng)
		Pack.TYPE_DICE_MOD:
			return Pack.dice_mod_pack(rng)
	return Pack.number_pack(rng)

static func _add_cash(items: Array[Dictionary], money_points: int, energy: int) -> void:
	var dollars := maxi(money_points, 0) / POINTS_PER_DOLLAR
	if dollars > 0:
		items.append({"kind": ITEM_MONEY, "amount": dollars})
	if energy > 0:
		items.append({"kind": ITEM_ENERGY, "amount": energy})

static func _bundle(id: String, items: Array[Dictionary]) -> Dictionary:
	var spent := 0
	for item in items:
		spent += item_points(item)
	return {"id": id, "name": String(NAMES.get(id, id)), "items": items, "spent": spent}
