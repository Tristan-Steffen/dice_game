class_name PotPrize
extends RefCounted
## Die Gewinne des Topfs (docs/plan_topf_beute.md): EINE Preisleiter nach Seltenheit. Nach dem Boss
## zum Topf-Preis von oben nach unten, eine große Hand prägt zum Hand-Preis als Beute. Rein.

## Stufen von oben nach unten, je Seltenheit (Pack.RARITY_*) ihr Topf-Preis in Gems (× 0,7 zum Ausgleich der Deals). [U]
const TIERS: Array[int] = [Pack.RARITY_LEGENDARY, Pack.RARITY_EPIC, Pack.RARITY_RARE, Pack.RARITY_COMMON]
const PRICES := {Pack.RARITY_LEGENDARY: 5600, Pack.RARITY_EPIC: 1700, Pack.RARITY_RARE: 560,
	Pack.RARITY_COMMON: 210}
## Der Hand-Preis ist immer dieser Anteil des Topf-Preises.
const HAND_RATE := 0.5
## Chance, daß eine Hand über einem Hand-Preis prägt; static var, damit Tests sie festhalten. [U]
static var MINT_CHANCE := 0.3

const ITEM_STAMP := "stamp"
const ITEM_PART := "part"
const ITEM_SOUL := "soul"
const ITEM_CHARM := "charm"
const ITEM_MONEY := "money"
const ITEM_ENERGY := "energy"
const ITEM_POWERBANK := "powerbank"
## Nur als Boss-Lohn, nie aus dem Topf.
const ITEM_PROJECTOR := "projector"

## Arten der Chancen-Tabelle; TYPE_NUMBER trägt ab Selten auch die Sonderstempel.
const TYPE_NUMBER := "number"
const TYPE_MATERIAL := "material"
const TYPE_PART := "part"
const TYPE_CHARM := "charm"
const TYPE_SOUL := "soul"
const TYPE_MONEY := "money"
const TYPE_ENERGY := "energy"
const TYPE_POWERBANK := "powerbank"
const TYPES: Array[String] = [TYPE_NUMBER, TYPE_MATERIAL, TYPE_PART, TYPE_MONEY, TYPE_ENERGY, TYPE_CHARM, TYPE_SOUL,
	TYPE_POWERBANK]
## Prozent je Art und Stufe; Charms nur legendär, die Powerbank nur episch. [U]
const TYPE_WEIGHTS := {
	Pack.RARITY_COMMON: {TYPE_NUMBER: 27, TYPE_MATERIAL: 24, TYPE_PART: 18, TYPE_MONEY: 13, TYPE_ENERGY: 10,
		TYPE_CHARM: 0, TYPE_SOUL: 8, TYPE_POWERBANK: 0},
	Pack.RARITY_RARE: {TYPE_NUMBER: 23, TYPE_MATERIAL: 23, TYPE_PART: 22, TYPE_MONEY: 13, TYPE_ENERGY: 10,
		TYPE_CHARM: 0, TYPE_SOUL: 9, TYPE_POWERBANK: 0},
	Pack.RARITY_EPIC: {TYPE_NUMBER: 17, TYPE_MATERIAL: 21, TYPE_PART: 21, TYPE_MONEY: 13, TYPE_ENERGY: 12,
		TYPE_CHARM: 0, TYPE_SOUL: 10, TYPE_POWERBANK: 6},
	Pack.RARITY_LEGENDARY: {TYPE_NUMBER: 17, TYPE_MATERIAL: 20, TYPE_PART: 20, TYPE_MONEY: 11, TYPE_ENERGY: 10,
		TYPE_CHARM: 14, TYPE_SOUL: 8, TYPE_POWERBANK: 0},
}
## Chips in $ und Energie je Stufe, etwas über dem Ladenpreis eines Stempels dieser Seltenheit. [U]
const MONEY_AMOUNTS := {Pack.RARITY_COMMON: 10, Pack.RARITY_RARE: 20, Pack.RARITY_EPIC: 35, Pack.RARITY_LEGENDARY: 60}
const ENERGY_AMOUNTS := {Pack.RARITY_COMMON: 1, Pack.RARITY_RARE: 2, Pack.RARITY_EPIC: 4, Pack.RARITY_LEGENDARY: 6}
## Anteil der Sonderstempel unter TYPE_NUMBER, soweit es welche dieser Seltenheit gibt.
const SPECIAL_SHARE := 0.25
## Rundungs-Spiel gegen 0,999…
const EPS := 0.000001

static func price(tier: int) -> int:
	return int(PRICES.get(tier, 0))

static func hand_price(tier: int) -> int:
	return int(floor(float(price(tier)) * HAND_RATE + EPS))

## Die höchste Stufe, die ein Hand-Wert zum Hand-Preis bezahlt (−1 = keine).
static func hand_tier(value: int) -> int:
	for tier in TIERS:
		if value >= hand_price(tier):
			return tier
	return -1

## Stückzahl je Stufe in TIERS-Folge (oben zuerst), wenn worth von oben nach unten ausgegeben wird.
static func counts(worth: int) -> Array[int]:
	var out: Array[int] = []
	var rest := maxi(worth, 0)
	for tier in TIERS:
		var n := rest / price(tier)
		out.append(n)
		rest -= n * price(tier)
	return out

## Der kleinste Abstand zum nächsten Stück: {tier, gems}; bei Gleichstand die höhere Stufe.
static func next_gap(worth: int) -> Dictionary:
	var out := {}
	var rest := maxi(worth, 0)
	for tier in TIERS:
		var gap := price(tier) - rest % price(tier)
		if out.is_empty() or gap < int(out["gems"]):
			out = {"tier": tier, "gems": gap}
		rest %= price(tier)
	return out

## Was nach dem Ausgeben von worth übrigbleibt und verfällt.
static func rest_of(worth: int) -> int:
	var rest := maxi(worth, 0)
	for tier in TIERS:
		rest %= price(tier)
	return rest

## Summe der Topf-Preise dieser Stücke.
static func spent(items: Array) -> int:
	var total := 0
	for item: Dictionary in items:
		total += price(int(item.get("tier", 0)))
	return total

## Die Stücke für worth, von oben nach unten; jedes würfelt seine Art und sein Stück.
static func roll(run: GameRun, worth: int, rng: RandomNumberGenerator = null) -> Array[Dictionary]:
	var room := room_of(run)
	var out: Array[Dictionary] = []
	var numbers := counts(worth)
	for i in TIERS.size():
		for k in numbers[i]:
			out.append(roll_piece(run, TIERS[i], rng, room))
	return out

## Was frei ist: Steckplätze, Projektoren (ports: noch baubare), Energie-Speicher und Speicher-Reihen ohne die
## liegende Beute, die ausgelegten Löhne der Etappe und Gewinne und Einsätze laufender Wetten; gehaltene Essenzen und Charms samt diesen.
## Ohne Lauf (Tests): alles frei. roll_piece schreibt hinein, was es greift.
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
		held.append_array(run.promised_pieces())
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
	return {"parts": parts, "projectors": projectors, "souls": souls, "charms": charms, "charm_pool": pool,
		"energy": energy, "rows": rows, "ports": ports}

## Geht diese Art in dieser Stufe gerade? Stempel und Geld immer.
static func type_open(type: String, tier: int, room: Dictionary) -> bool:
	match type:
		TYPE_PART:
			return not _fitting_parts(tier, room).is_empty()
		TYPE_CHARM:
			return int(room["projectors"]) != 0 and not _charms_of(tier, room).is_empty()
		TYPE_SOUL:
			return not _souls_of(tier, room).is_empty()
		TYPE_ENERGY:
			# Überlauf verfiele: sie fällt nur, wenn sie ganz in den Speicher paßt.
			return int(room["energy"]) < 0 or int(room["energy"]) >= int(ENERGY_AMOUNTS[tier])
		TYPE_POWERBANK:
			return tier == GameRun.POWERBANK_RARITY and int(room["rows"]) != 0
	return true

## Die Art eines Stücks nach TYPE_WEIGHTS über die Arten, die gehen.
static func roll_type(run: GameRun, tier: int, rng: RandomNumberGenerator = null, room: Dictionary = {}) -> String:
	if room.is_empty():
		room = room_of(run)
	var weights: Dictionary = TYPE_WEIGHTS.get(tier, TYPE_WEIGHTS[Pack.RARITY_COMMON])
	var total := 0
	for type in TYPES:
		if type_open(type, tier, room):
			total += int(weights.get(type, 0))
	var pick := (rng.randi_range(1, total) if rng != null else randi_range(1, total))
	for type in TYPES:
		if type_open(type, tier, room):
			pick -= int(weights.get(type, 0))
			if pick <= 0:
				return type
	return TYPE_NUMBER

## EIN Stück genau dieser Seltenheit: {kind, tier, pack | part | charm | amount}.
static func roll_piece(run: GameRun, tier: int, rng: RandomNumberGenerator = null, room: Dictionary = {}) -> Dictionary:
	if room.is_empty():
		room = room_of(run)
	match roll_type(run, tier, rng, room):
		TYPE_MATERIAL:
			return {"kind": ITEM_STAMP, "tier": tier, "pack": Pack.material_pack(rng, tier)}
		TYPE_PART:
			var part := ComboPart.pick_weighted(_fitting_parts(tier, room), rng).instantiate()
			if not (room["parts"] as Dictionary).is_empty():
				ComboRows.claim(room["parts"], part)
			return {"kind": ITEM_PART, "tier": tier, "part": part}
		TYPE_CHARM:
			var charms := _charms_of(tier, room)
			var charm := charms[_index(charms.size(), rng)]
			_use(room, "projectors")
			(room["charms"] as Array[String]).append(charm.id)
			return {"kind": ITEM_CHARM, "tier": tier, "charm": charm}
		TYPE_SOUL:
			var souls := _souls_of(tier, room)
			var soul := souls[_index(souls.size(), rng)]
			(room["souls"] as Array[String]).append(soul)
			return {"kind": ITEM_SOUL, "tier": tier, "pack": Pack.essence_card(soul)}
		TYPE_MONEY:
			return money_piece(tier)
		TYPE_ENERGY:
			if int(room["energy"]) > 0:
				room["energy"] = maxi(0, int(room["energy"]) - int(ENERGY_AMOUNTS[tier]))
			return energy_piece(tier)
		TYPE_POWERBANK:
			_use(room, "rows")
			return powerbank_piece()
	var special: Pack = null
	if tier >= Pack.RARITY_RARE and (rng.randf() if rng != null else randf()) < SPECIAL_SHARE:
		special = special_stamp(tier, rng)
	return {"kind": ITEM_STAMP, "tier": tier, "pack": special if special != null else Pack.number_pack(rng, tier)}

## Chips bzw. Energie einer Stufe; serial macht gleiche Stücke unterscheidbar.
static func money_piece(tier: int) -> Dictionary:
	return {"kind": ITEM_MONEY, "tier": tier, "amount": int(MONEY_AMOUNTS[tier]), "serial": _next_serial()}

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

## Ein Sonderstempel genau dieser Seltenheit (null = es gibt keinen): Pfeil, Katalysatoren, Operatoren.
static func special_stamp(tier: int, rng: RandomNumberGenerator = null) -> Pack:
	var keys: Array[String] = []
	if Pack.POINTER_RARITY == tier:
		keys.append(Engraving.POINTER)
	for id in Pack.catalyst_ids():
		if Pack.catalyst_rarity(id) == tier:
			keys.append(id)
	for op_id: String in StampNet.OPERATOR_IDS:
		if StampNet.operator_rarity(op_id) == tier:
			keys.append(op_id)
	if keys.is_empty():
		return null
	var key := keys[_index(keys.size(), rng)]
	if key == Engraving.POINTER:
		return Pack.fixed_engraving_pack(Engraving.by_id(Engraving.POINTER), Pack.ENGRAVING_PACK_COUNT,
			Pack.SPECIAL_PRICE, rng)
	if Pack.catalyst_ids().has(key):
		return Pack.catalyst(key)
	return Pack.operator_pack(key, rng)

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

## Gleiche Zusammensetzung (Art und Seltenheit je Stück) heißt gleicher Satz.
static func signature(items: Array) -> Array:
	var out: Array = []
	for item: Dictionary in items:
		out.append([String(item.get("kind", "")), int(item.get("tier", 0))])
	return out

## Ein Platz weniger frei (−1 = unbegrenzt bleibt).
static func _use(room: Dictionary, key: String) -> void:
	if int(room[key]) > 0:
		room[key] = int(room[key]) - 1

## Die Module dieser Stufe, die noch einen Platz oder Zwilling finden (parts leer = alles frei).
static func _fitting_parts(tier: int, room: Dictionary) -> Array[ComboPart]:
	var parts: Dictionary = room["parts"]
	return _parts_of(tier).filter(func(part: ComboPart) -> bool: return parts.is_empty() or ComboRows.fits(parts, part))

static func _parts_of(tier: int) -> Array[ComboPart]:
	var key := Pack.RARITY_KEYS[clampi(tier, 0, Pack.RARITY_LEGENDARY)]
	var out: Array[ComboPart] = []
	for part in ComboPart.pool(false):
		if part.rarity == key:
			out.append(part)
	# Legendäre Module gibt es nur im Schwarzmarkt: dann greift der Topf dort.
	if out.is_empty():
		for part in ComboPart.all():
			if part.rarity == key:
				out.append(part)
	return out

static func _charms_of(tier: int, room: Dictionary) -> Array[Charm]:
	var out: Array[Charm] = []
	if tier != Pack.RARITY_LEGENDARY:
		return out
	var held: Array[String] = room["charms"]
	for charm: Charm in room["charm_pool"]:
		if charm.rarity == Charm.RARITY_LEGENDARY and not held.has(charm.id):
			out.append(charm)
	return out

static func _souls_of(tier: int, room: Dictionary) -> Array[String]:
	var held: Array[String] = room["souls"]
	var out: Array[String] = []
	for essence in Essence.tradeable():
		if int(essence.rarity) == tier and not held.has(essence.id):
			out.append(essence.id)
	return out

static func _index(size: int, rng: RandomNumberGenerator) -> int:
	return rng.randi_range(0, size - 1) if rng != null else randi_range(0, size - 1)
