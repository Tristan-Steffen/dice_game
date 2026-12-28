class_name PotPrize
extends RefCounted
## EIN Stück der Mitte, wie es als Beute in der Grube liegt: {kind, tier, pack | part | charm | amount}. Hier stehen
## Beträge, Namen, Preise und was gerade Platz hat; gewürfelt wird in StageRewards. Rein.

const ITEM_STAMP := "stamp"
const ITEM_PART := "part"
const ITEM_SOUL := "soul"
const ITEM_CHARM := "charm"
const ITEM_MONEY := "money"
const ITEM_ENERGY := "energy"
const ITEM_POWERBANK := "powerbank"
const ITEM_PROJECTOR := "projector"

const KIND_NAMES := {ITEM_STAMP: "Stempel", ITEM_PART: "Modul", ITEM_SOUL: "Essenz", ITEM_CHARM: "Charm",
	ITEM_MONEY: "Chips", ITEM_ENERGY: "Energie", ITEM_POWERBANK: "Powerbank", ITEM_PROJECTOR: "Projektor"}
## Chips in $ und Energie je Stufe, etwas über dem Ladenpreis eines Stempels dieser Seltenheit. [U]
const MONEY_AMOUNTS := {Pack.RARITY_COMMON: 10, Pack.RARITY_RARE: 20, Pack.RARITY_EPIC: 35, Pack.RARITY_LEGENDARY: 60}
const ENERGY_AMOUNTS := {Pack.RARITY_COMMON: 1, Pack.RARITY_RARE: 2, Pack.RARITY_EPIC: 4, Pack.RARITY_LEGENDARY: 6}
## Rundungs-Spiel gegen 0,999…
const EPS := 0.000001

## Was frei ist: Steckplätze, Projektoren (ports: noch baubare), Energie-Speicher und Speicher-Reihen ohne die
## liegende Beute und die Gewinne und Einsätze laufender Wetten; gehaltene Essenzen und Charms samt diesen. Ohne Lauf
## (Tests): alles frei. StageRewards schreibt hinein, was es greift.
static func room_of(run: GameRun) -> Dictionary:
	var souls: Array[String] = []
	var charms: Array[String] = []
	var parts := {}
	var projectors := -1
	var energy := -1
	var rows := -1
	var ports := -1
	var pool := GameRun.unparked(Charm.offerable(Charm.all(), [] as Array[String]))
	if run != null:
		souls = run.owned_essence_ids()
		for charm in run.owned_charms:
			charms.append(charm.id)
		parts = run.part_room()
		projectors = maxi(0, run.charm_capacity() - run.owned_charms.size())
		energy = maxi(0, run.energy_cap() - run.energy)
		rows = maxi(0, ceili(float(GameRun.ENERGY_CAP_LIMIT - run.energy_cap()) / GameRun.ENERGY_ROW))
		ports = GameRun.MAX_PROJECTORS - run.projectors
		pool = run.offerable_charms()
		var held: Array[Dictionary] = run.pot.loot.duplicate()
		for bet in run.active_side_bets:
			for item: Dictionary in [bet.prize, bet.stake_item]:
				if not item.is_empty():
					held.append(item)
		for item in held:
			match String(item.get("kind", "")):
				ITEM_PART:
					ComboRows.claim(parts, item["part"] as ComboPart)
				ITEM_CHARM:
					projectors = maxi(0, projectors - 1)
					charms.append((item["charm"] as Charm).id)
				ITEM_SOUL:
					souls.append((item["pack"] as Pack).essence_id)
				ITEM_ENERGY:
					energy = maxi(0, energy - int(item["amount"]))
				ITEM_POWERBANK:
					rows = maxi(0, rows - 1)
				ITEM_PROJECTOR:
					ports = maxi(0, ports - 1)
	return {"parts": parts, "projectors": projectors, "souls": souls, "charms": charms, "charm_pool": pool,
		"energy": energy, "rows": rows, "ports": ports}

## Chips bzw. Energie einer Stufe; serial macht gleiche Stücke unterscheidbar.
static func money_piece(tier: int) -> Dictionary:
	return chips(int(MONEY_AMOUNTS[tier]), tier)

static func chips(amount: int, tier: int) -> Dictionary:
	return {"kind": ITEM_MONEY, "tier": tier, "amount": amount, "serial": _next_serial()}

static func energy_piece(tier: int) -> Dictionary:
	return {"kind": ITEM_ENERGY, "tier": tier, "amount": int(ENERGY_AMOUNTS[tier]), "serial": _next_serial()}

## +1 Reihe Energie-Speicher, immer in ihrer einen Seltenheit.
static func powerbank_piece() -> Dictionary:
	return {"kind": ITEM_POWERBANK, "tier": GameRun.POWERBANK_RARITY, "serial": _next_serial()}

## +1 Charm-Projektor.
static func projector_piece() -> Dictionary:
	return {"kind": ITEM_PROJECTOR, "tier": Pack.RARITY_EPIC, "serial": _next_serial()}

## Der Name ohne das Wort der Art, für enge Plätze.
static func short_name(item: Dictionary) -> String:
	match String(item.get("kind", "")):
		ITEM_CHARM:
			return (item["charm"] as Charm).display_name
		ITEM_SOUL:
			return (item["pack"] as Pack).display_name
	return item_name(item)

## Name eines Stücks.
static func item_name(item: Dictionary) -> String:
	match String(item.get("kind", "")):
		ITEM_PART:
			return (item["part"] as ComboPart).display_name
		ITEM_CHARM:
			return "Charm %s" % short_name(item)
		ITEM_SOUL:
			return "Essenz %s" % short_name(item)
		ITEM_MONEY:
			return "$%d in Chips" % int(item["amount"])
		ITEM_ENERGY:
			return "%d Energie" % int(item["amount"])
		ITEM_POWERBANK:
			return "Powerbank"
		ITEM_PROJECTOR:
			return "Projektor"
	var pack: Pack = item.get("pack")
	return pack.display_name if pack != null else ""

static var _serial := 0

static func _next_serial() -> int:
	_serial += 1
	return _serial

## Ladenpreis eines Stücks in $ (zahlt, wenn Modul, Charm oder Projektor keinen Platz mehr finden).
static func shop_price(item: Dictionary) -> int:
	match String(item.get("kind", "")):
		ITEM_PART:
			return (item["part"] as ComboPart).price
		ITEM_CHARM:
			return (item["charm"] as Charm).price
		ITEM_STAMP, ITEM_SOUL:
			return (item["pack"] as Pack).price
		ITEM_PROJECTOR:
			return int(MONEY_AMOUNTS[Pack.RARITY_EPIC])
	return 0

## Ein Platz weniger frei (−1 = unbegrenzt bleibt).
static func _use(room: Dictionary, key: String) -> void:
	if int(room[key]) > 0:
		room[key] = int(room[key]) - 1

static func _parts_of(tier: int) -> Array[ComboPart]:
	var key := Pack.RARITY_KEYS[clampi(tier, 0, Pack.RARITY_LEGENDARY)]
	var out: Array[ComboPart] = []
	for part in ComboPart.pool(false):
		if part.rarity == key:
			out.append(part)
	# Legendäre Module gibt es nur im Schwarzmarkt: dann greift auch die Mitte dort.
	if out.is_empty():
		for part in ComboPart.all():
			if part.rarity == key:
				out.append(part)
	return out

static func _souls_of(tier: int, room: Dictionary) -> Array[String]:
	var held: Array[String] = room["souls"]
	var out: Array[String] = []
	for essence in Essence.tradeable():
		if int(essence.rarity) == tier and not held.has(essence.id):
			out.append(essence.id)
	return out
