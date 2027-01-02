class_name StageRewards
extends RefCounted
## Würfelt die Beute des Turms: Art und Seltenheit, sobald eine Reihe aushängt, den Inhalt erst beim Abriß. Stücke haben
## die Form von PotPrize.

## Arten und ihr Gewicht. Geld ist nie dabei, das zahlen die Lampen. [U]
const KIND_WEIGHTS := {PotPrize.ITEM_STAMP: 40, PotPrize.ITEM_PART: 25, PotPrize.ITEM_ENERGY: 20, PotPrize.ITEM_SOUL: 15}
## Was eine Wette zahlen kann (geparkt).
const BET_KINDS: Array[String] = [PotPrize.ITEM_STAMP, PotPrize.ITEM_PART, PotPrize.ITEM_SOUL, PotPrize.ITEM_CHARM,
	PotPrize.ITEM_MONEY, PotPrize.ITEM_ENERGY]
## Charm-Seltenheit auf der Skala der Stücke.
const CHARM_TIERS := {Charm.RARITY_COMMON: Pack.RARITY_COMMON, Charm.RARITY_UNCOMMON: Pack.RARITY_UNCOMMON,
	Charm.RARITY_RARE: Pack.RARITY_RARE, Charm.RARITY_EPIC: Pack.RARITY_EPIC,
	Charm.RARITY_LEGENDARY: Pack.RARITY_LEGENDARY}

# --- Stücke --------------------------------------------------------------------------

## Die Beute einer Reihe, count Zeichen {kind, tier}; rise hebt die Chancen.
static func roll_row(count: int, rise: int, rng: RandomNumberGenerator = null) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for n in count:
		out.append({"kind": _pick_kind(rng), "tier": roll_tier(Stage.ratio_at(rise), Pack.RARITY_COMMON, rng)})
	return out

static func _pick_kind(rng: RandomNumberGenerator) -> String:
	var total := 0
	for kind: String in KIND_WEIGHTS:
		total += int(KIND_WEIGHTS[kind])
	var pick := _index(total, rng)
	for kind: String in KIND_WEIGHTS:
		pick -= int(KIND_WEIGHTS[kind])
		if pick < 0:
			return kind
	return PotPrize.ITEM_STAMP

## Das Stück zu einem Zeichen: genau seine Art und Seltenheit, möglichst eines, das Platz findet; sonst zahlt es beim
## Nehmen seinen Ladenpreis. room (PotPrize.room_of) läuft über alle Stücke derselben Buchung mit.
static func roll_item(prize: Dictionary, room: Dictionary, rng: RandomNumberGenerator = null) -> Dictionary:
	var kind := String(prize["kind"])
	var tier := int(prize["tier"])
	for fits: bool in [true, false]:
		var item := _piece(kind, tier, 1, room, fits, rng)
		if not item.is_empty():
			return item
	# Jede Essenz dieser Seltenheit ist schon da: dann noch einmal eine davon.
	if kind == PotPrize.ITEM_SOUL:
		var again := PotPrize._souls_of(tier, {"souls": [] as Array[String]})
		if not again.is_empty():
			return {"kind": kind, "tier": tier, "pack": Pack.essence_card(again[_index(again.size(), rng)])}
	return _stamp(tier, rng)

## Eine Seltenheit ab from nach den Anteilen von Stage.shares; q = 0 bleibt bei from.
static func roll_tier(q: float, from: int, rng: RandomNumberGenerator = null) -> int:
	var odds := Stage.shares(q, from)
	var pick := rng.randf() if rng != null else randf()
	for tier in Pack.RARITIES:
		pick -= float(odds[tier])
		if pick < 0.0:
			return tier
	return from

## Ein Stück genau dieser Seltenheit, seine Art gewürfelt aus denen, die Platz haben (Wetten).
static func roll_piece(run: GameRun, tier: int, rng: RandomNumberGenerator = null, room: Dictionary = {}) -> Dictionary:
	if room.is_empty():
		room = PotPrize.room_of(run)
	var kinds := BET_KINDS.duplicate()
	_shuffle(kinds, rng)
	for kind in kinds:
		var item := _piece(kind, tier, 1, room, true, rng)
		if not item.is_empty():
			return item
	return _stamp(tier, rng)

## Ein Stück genau dieser Art und Seltenheit; {} = gibt es nicht oder findet keinen Platz.
static func _piece(kind: String, tier: int, level: int, room: Dictionary, fits: bool, rng: RandomNumberGenerator) -> Dictionary:
	match kind:
		PotPrize.ITEM_STAMP:
			return _stamp(tier, rng)
		PotPrize.ITEM_MONEY:
			return PotPrize.money_piece(tier)
		PotPrize.ITEM_ENERGY:
			var amount := int(PotPrize.ENERGY_AMOUNTS[tier])
			# Überlauf verfiele: Platz hat sie nur, wenn sie ganz in den Speicher paßt.
			if fits and int(room["energy"]) >= 0 and int(room["energy"]) < amount:
				return {}
			if int(room["energy"]) > 0:
				room["energy"] = maxi(0, int(room["energy"]) - amount)
			return PotPrize.energy_piece(tier)
		PotPrize.ITEM_SOUL:
			var souls := CardPack.pulled(PotPrize._souls_of(tier, room), ItemPath.ESSENCE, _paths(room))
			if souls.is_empty():
				return {}
			var soul: String = souls[_index(souls.size(), rng)]
			(room["souls"] as Array[String]).append(soul)
			return {"kind": kind, "tier": tier, "pack": Pack.essence_card(soul)}
		PotPrize.ITEM_CHARM:
			var charms := _charms_of(tier, room)
			if charms.is_empty() or (fits and int(room["projectors"]) == 0):
				return {}
			var charm := _pick_charm(charms, rng)
			PotPrize._use(room, "projectors")
			(room["charms"] as Array[String]).append(charm.id)
			return {"kind": kind, "tier": tier, "charm": charm}
		PotPrize.ITEM_PART:
			return _part(tier, level, room, fits, rng)
	return {}

static func _stamp(tier: int, rng: RandomNumberGenerator) -> Dictionary:
	var pack := Pack.number_pack(rng, tier) if _index(2, rng) == 0 else Pack.material_pack(rng, tier)
	return {"kind": PotPrize.ITEM_STAMP, "tier": tier, "pack": pack}

static func _part(tier: int, level: int, room: Dictionary, fits: bool, rng: RandomNumberGenerator) -> Dictionary:
	var parts := _parts_for(tier, level, room, fits)
	if parts.is_empty():
		return {}
	var picked := ComboPart.pick_weighted(parts, rng, _paths(room)).instantiate()
	if not (room["parts"] as Dictionary).is_empty():
		ComboRows.claim(room["parts"], picked)
	return {"kind": PotPrize.ITEM_PART, "tier": tier, "part": picked}

## Die Wege des Laufs, für den dieser Platz gerechnet ist.
static func _paths(room: Dictionary) -> Dictionary:
	return (room["run"] as GameRun).paths if room["run"] != null else {}

## Die Module dieser Seltenheit; level gilt für die, die Stufen kennen, dazu die Schritte ihres Wegs.
static func _parts_for(tier: int, level: int, room: Dictionary, fits: bool) -> Array[ComboPart]:
	var out: Array[ComboPart] = []
	for part in PotPrize._parts_of(tier):
		if part.has_levels():
			part.level = part.found_level(level, _paths(room))
		if not fits or (room["parts"] as Dictionary).is_empty() or ComboRows.fits(room["parts"], part):
			out.append(part)
	return out

static func _charms_of(tier: int, room: Dictionary) -> Array[Charm]:
	var out: Array[Charm] = []
	for charm: Charm in PotPrize.charm_pool(room):
		if int(CHARM_TIERS.get(charm.rarity, 0)) == tier and not (room["charms"] as Array[String]).has(charm.id):
			out.append(charm)
	return out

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

static func _shuffle(list: Array, rng: RandomNumberGenerator) -> void:
	for i in range(list.size() - 1, 0, -1):
		var k := _index(i + 1, rng)
		var held: Variant = list[i]
		list[i] = list[k]
		list[k] = held

static func _index(count: int, rng: RandomNumberGenerator) -> int:
	return rng.randi_range(0, count - 1) if rng != null else randi_range(0, count - 1)
