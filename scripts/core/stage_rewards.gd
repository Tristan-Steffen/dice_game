class_name StageRewards
extends RefCounted
## Würfelt eine Etappe fertig: Löhne der Abschnitte, Bosse mit Kondition und Lohn. Das gezeigte Stück ist
## das gebuchte; Stücke haben die Form von PotPrize.

const BOSS_MONEY := 20  # [U]
const BOSS_PART_LEVEL := 2

## Jeder Abschnitt zahlt EIN Stück als Beute in den Topf ({item}). Arten je Abschnitt; auf derselben Höhe
## liegen an den drei Balken drei verschiedene.
const SECTION_KINDS: Array = [
	[PotPrize.ITEM_STAMP, PotPrize.ITEM_PART, PotPrize.ITEM_MONEY, PotPrize.ITEM_ENERGY],
	[PotPrize.ITEM_STAMP, PotPrize.ITEM_PART, PotPrize.ITEM_SOUL, PotPrize.ITEM_CHARM],
	[PotPrize.ITEM_STAMP, PotPrize.ITEM_PART, PotPrize.ITEM_SOUL, PotPrize.ITEM_CHARM]]
## Seltenheiten je Abschnitt auf Ladenstufe 1 und ihre Verschiebung je Stufe. [U]
const SECTION_WEIGHTS: Array = [[80, 18, 2, 0], [55, 34, 10, 1], [20, 50, 25, 5]]
const PIECE_SHIFT: Array[int] = [-5, 2, 2, 1]
const BOSS_KINDS: Array[String] = [PotPrize.ITEM_PROJECTOR, PotPrize.ITEM_CHARM, PotPrize.ITEM_STAMP,
	PotPrize.ITEM_SOUL, PotPrize.ITEM_PART, PotPrize.ITEM_POWERBANK]
## Charm-Seltenheit auf der Skala der Stücke.
const CHARM_TIERS := {Charm.RARITY_COMMON: Pack.RARITY_COMMON, Charm.RARITY_UNCOMMON: Pack.RARITY_COMMON,
	Charm.RARITY_RARE: Pack.RARITY_RARE, Charm.RARITY_LEGENDARY: Pack.RARITY_LEGENDARY}

## last_clauses: die Konditionen der vorigen Etappe, sie kommen nur wieder, wenn sonst welche fehlen.
static func roll_stage(run: GameRun, goal: int, last_clauses: Array[String] = [],
		rng: RandomNumberGenerator = null) -> Stage:
	var room := PotPrize.room_of(run)
	# Die Bosse greifen zuerst nach freien Plätzen.
	var boss_pieces := roll_boss_pieces(room, rng)
	var pieces := roll_section_pieces(run.shop_tier(), room, rng)
	var clauses := roll_clauses(run, last_clauses, rng)
	var sections: Array = []
	var bosses: Array = []
	for i in Stage.BAR_COUNT:
		sections.append(pieces.map(func(row: Array) -> Dictionary: return {"item": row[i]}))
		bosses.append({"clause": clauses[i], "reward": boss_pieces[i]})
	return Stage.new(goal, sections, bosses)

## Drei verschiedene Konditionen.
static func roll_clauses(run: GameRun, last_clauses: Array[String] = [],
		rng: RandomNumberGenerator = null) -> Array[String]:
	var fresh: Array[String] = []
	var again: Array[String] = []
	for clause_id in DealClause.boss_ids():
		if run.clause_offerable(clause_id):
			(again if last_clauses.has(clause_id) else fresh).append(clause_id)
	var out: Array[String] = []
	while out.size() < Stage.BAR_COUNT:
		var pool := fresh if not fresh.is_empty() else again
		out.append(pool.pop_at(_index(pool.size(), rng)))
	return out

## Je Abschnitt die Stücke der drei Balken: [Abschnitt][Balken].
static func roll_section_pieces(shop_tier: int, room: Dictionary, rng: RandomNumberGenerator = null) -> Array:
	var out: Array = []
	for k in Stage.SECTIONS:
		var kinds: Array[String] = []
		kinds.assign(SECTION_KINDS[k])
		out.append(_three_kinds(kinds, func(kind: String, fits: bool) -> Dictionary:
			return _piece(kind, roll_tier(k, shop_tier, rng), room, fits, rng), rng))
	return out

static func roll_boss_pieces(room: Dictionary, rng: RandomNumberGenerator = null) -> Array[Dictionary]:
	return _three_kinds(BOSS_KINDS, func(kind: String, fits: bool) -> Dictionary:
		return _boss_piece(kind, room, fits, rng), rng)

static func roll_tier(section: int, shop_tier: int, rng: RandomNumberGenerator = null) -> int:
	var weights: Array[int] = []
	var total := 0
	for i in PIECE_SHIFT.size():
		weights.append(maxi(0, int(SECTION_WEIGHTS[section][i]) + PIECE_SHIFT[i] * (shop_tier - 1)))
		total += weights[i]
	var pick := _index(total, rng)
	for i in weights.size():
		pick -= weights[i]
		if pick < 0:
			return i
	return Pack.RARITY_COMMON

## Drei Stücke verschiedener Art. Zuerst Arten, die Platz finden; reichen sie nicht, auch ohne Platz
## (dann zahlt das Stück seinen Ladenpreis).
static func _three_kinds(kinds: Array[String], make: Callable, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var left := kinds.duplicate()
	for i in range(left.size() - 1, 0, -1):
		var k := _index(i + 1, rng)
		var held: Variant = left[i]
		left[i] = left[k]
		left[k] = held
	var out: Array[Dictionary] = []
	for fits: bool in [true, false]:
		for kind: String in left.duplicate():
			if out.size() >= Stage.BAR_COUNT:
				return out
			var item: Dictionary = make.call(kind, fits)
			if not item.is_empty():
				out.append(item)
				left.erase(kind)
	return out

## Das Stück eines Abschnitts; gibt es die Seltenheit nicht, die nächstliegende. {} = geht nicht.
static func _piece(kind: String, tier: int, room: Dictionary, fits: bool, rng: RandomNumberGenerator) -> Dictionary:
	match kind:
		PotPrize.ITEM_STAMP:
			return _stamp(tier, rng)
		PotPrize.ITEM_CHARM:
			for t in _tiers_from(tier):
				var charms := _charms(room, "").filter(func(charm: Charm) -> bool:
					return int(CHARM_TIERS.get(charm.rarity, 0)) == t)
				if not charms.is_empty():
					return _charm(charms, room, fits, rng)
		PotPrize.ITEM_MONEY:
			return PotPrize.money_piece(tier)
		PotPrize.ITEM_ENERGY:
			var amount := int(PotPrize.ENERGY_AMOUNTS[tier])
			if fits and int(room["energy"]) >= 0 and int(room["energy"]) < amount:
				return {}
			if int(room["energy"]) > 0:
				room["energy"] = maxi(0, int(room["energy"]) - amount)
			return PotPrize.energy_piece(tier)
		PotPrize.ITEM_SOUL:
			for t in _tiers_from(tier):
				var souls := PotPrize._souls_of(t, room)
				if not souls.is_empty():
					return _soul(souls, t, room, rng)
		PotPrize.ITEM_PART:
			for t in _tiers_from(tier):
				var parts := ComboPart.pool(false).filter(func(part: ComboPart) -> bool:
					return part.rarity == Pack.RARITY_KEYS[t] and (not fits or _part_fits(room, part)))
				if not parts.is_empty():
					return _part(parts, room, rng)
	return {}

static func _boss_piece(kind: String, room: Dictionary, fits: bool, rng: RandomNumberGenerator) -> Dictionary:
	match kind:
		PotPrize.ITEM_PROJECTOR:
			return PotPrize.projector_piece() if int(room["ports"]) != 0 else {}
		PotPrize.ITEM_POWERBANK:
			return PotPrize.powerbank_piece() if int(room["rows"]) != 0 else {}
		PotPrize.ITEM_STAMP:
			return _stamp(Pack.RARITY_EPIC, rng)
		PotPrize.ITEM_CHARM:
			return _charm(_charms(room, Charm.RARITY_RARE), room, fits, rng)
		PotPrize.ITEM_SOUL:
			var souls := PotPrize._souls_of(Pack.RARITY_LEGENDARY, room)
			return _soul(souls, Pack.RARITY_LEGENDARY, room, rng) if not souls.is_empty() else {}
		PotPrize.ITEM_PART:
			var parts: Array[ComboPart] = []
			for part in ComboPart.pool(false):
				if part.has_levels():
					part.level = BOSS_PART_LEVEL
					if not fits or _part_fits(room, part):
						parts.append(part)
			return _part(parts, room, rng) if not parts.is_empty() else {}
	return {}

static func _tiers_from(tier: int) -> Array[int]:
	var out := Pack.RARITIES.duplicate()
	out.sort_custom(func(a: int, b: int) -> bool:
		return absi(a - tier) * 10 + a < absi(b - tier) * 10 + b)
	return out

static func _stamp(tier: int, rng: RandomNumberGenerator) -> Dictionary:
	var pack := Pack.number_pack(rng, tier) if _index(2, rng) == 0 else Pack.material_pack(rng, tier)
	return {"kind": PotPrize.ITEM_STAMP, "tier": tier, "pack": pack}

static func _soul(souls: Array[String], tier: int, room: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var soul := souls[_index(souls.size(), rng)]
	(room["souls"] as Array[String]).append(soul)
	return {"kind": PotPrize.ITEM_SOUL, "tier": tier, "pack": Pack.essence_card(soul)}

static func _part_fits(room: Dictionary, part: ComboPart) -> bool:
	return (room["parts"] as Dictionary).is_empty() or ComboRows.fits(room["parts"], part)

static func _part(parts: Array[ComboPart], room: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var part := ComboPart.pick_weighted(parts, rng).instantiate()
	if not (room["parts"] as Dictionary).is_empty():
		ComboRows.claim(room["parts"], part)
	return {"kind": PotPrize.ITEM_PART, "tier": maxi(0, Pack.RARITY_KEYS.find(part.rarity)), "part": part}

## Die ungehaltenen Charms der Auslage, wahlweise nur einer Seltenheit.
static func _charms(room: Dictionary, rarity: String) -> Array[Charm]:
	var out: Array[Charm] = []
	for charm: Charm in room["charm_pool"]:
		if (rarity == "" or charm.rarity == rarity) and not (room["charms"] as Array[String]).has(charm.id):
			out.append(charm)
	return out

static func _charm(pool: Array[Charm], room: Dictionary, fits: bool, rng: RandomNumberGenerator) -> Dictionary:
	if pool.is_empty() or (fits and int(room["projectors"]) == 0):
		return {}
	var charm := _pick_charm(pool, rng)
	PotPrize._use(room, "projectors")
	(room["charms"] as Array[String]).append(charm.id)
	return {"kind": PotPrize.ITEM_CHARM, "tier": int(CHARM_TIERS.get(charm.rarity, 0)), "charm": charm}

static func _pick_charm(pool: Array[Charm], rng: RandomNumberGenerator) -> Charm:
	var total := 0.0
	for charm in pool:
		total += charm.rarity_weight()
	var pick := (rng.randf() if rng != null else randf()) * total
	for charm in pool:
		pick -= charm.rarity_weight()
		if pick <= 0.0:
			return charm
	return pool.back()

static func _index(count: int, rng: RandomNumberGenerator) -> int:
	return rng.randi_range(0, count - 1) if rng != null else randi_range(0, count - 1)
