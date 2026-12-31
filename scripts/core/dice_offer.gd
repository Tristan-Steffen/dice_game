class_name DiceOffer
extends RefCounted
## Würfel-Vorlagen, der Augen-Rahmen der Fortschrittsstufe und der Zug der ESSENZEN
## (Essenz-Karten, Essenz-Pakete). Würfel werden nicht mehr verkauft.

## Vorlagen: values = erlaubte Augenzahlen je Seite; pasch=true erzeugt gehäufte hohe Seiten.
const TEMPLATES := [
	{"name": "Kraftwürfel", "style_id": "power", "count": 1, "price": 11, "values": [3, 4, 5, 6]},
	{"name": "Paschwürfel", "style_id": "pasch", "count": 1, "price": 12, "pasch": true},
	{"name": "Gerade Würfel", "style_id": "even", "count": 2, "price": 9, "values": [2, 4, 6]},
	{"name": "Ungerade Würfel", "style_id": "odd", "count": 2, "price": 7, "values": [1, 3, 5]},
	{"name": "Niedrige Serie", "style_id": "low", "count": 3, "price": 4, "values": [1, 2]},
	{"name": "Kleinserie", "style_id": "small", "count": 3, "price": 5, "values": [1, 2, 3]},
]

## Größte Augenzahl, die eine Vorlage von sich aus hergibt.
const MAX_TEMPLATE_FACE := 6
## Wachstum des Augen-Rahmens je Fortschrittsstufe: bis Stufe 10 verachtfacht er
## sich, aus einer 6 wird also eine ~48. Stufe 1 lässt den Würfel EXAKT so, wie er
## immer war - die besseren Würfel SIND der Fortschritt, deshalb bleibt der Preis,
## wo er ist. Für die Erkennung ändert sich nichts: die
## Kombinationsziffer ist seit jeher Wert % 10, eine 50 paart also als 0.
const TIER_FACE_GROWTH := 7.0 / 9.0
## Streuung um den Rahmen, damit nicht jeder Würfel dieselben runden Zahlen trägt.
const FACE_JITTER := 0.12

## Rahmen-Faktor der Augenzahlen auf dieser Fortschrittsstufe (Stufe 1 = 1.0).
static func tier_face_factor(tier: int) -> float:
	return 1.0 + TIER_FACE_GROWTH * float(clampi(tier, 1, GameRun.TIER_MAX) - 1)

## Größte Augenzahl, die auf dieser Stufe überhaupt fallen kann - die Obergrenze
## der Kurve, nicht ihr Regelfall. Kein Aufrufer im Spiel: sie ist das Orakel, an
## dem die Testreihe die echten Würfe misst, ohne die Formel nachzubauen.
static func max_face_for(tier: int) -> int:
	return maxi(MAX_TEMPLATE_FACE,
		int(round(float(MAX_TEMPLATE_FACE) * tier_face_factor(tier) * (1.0 + FACE_JITTER))))

## Chance von roll_essence ohne guaranteed.
const ESSENCE_CHANCE := 0.75

## Gewichte innerhalb der Träger - Handelsgase sind Flaschenware, Phänomene die
## Ausnahme.
const ESSENCE_RARITY_WEIGHTS := {
	Essence.Rarity.COMMON: 50,
	Essence.Rarity.UNCOMMON: 25,
	Essence.Rarity.RARE: 15,
	Essence.Rarity.EPIC: 8,
	Essence.Rarity.LEGENDARY: 2,
}

## Einzelner Würfel gemäß Vorlage: Seiten aus values, oder bei pasch=true
## 3..4 gleiche hohe Seiten plus Rest zufällig.
static func make_die(t: Dictionary, tier: int = 1) -> DieDefinition:
	var def := DieDefinition.new()
	var faces: Array[int] = []
	if t.get("pasch", false):
		var pasch_value: int = [3, 4, 5, 6].pick_random()
		var repeats: int = randi_range(3, 4)
		for i in 6:
			faces.append(pasch_value if i < repeats else randi_range(1, 6))
		faces.shuffle()
	else:
		var values: Array = t["values"]
		for i in 6:
			faces.append(int(values.pick_random()))
	# Der Laden wächst mit dem Casino; Stufe 1 läßt die Vorlage unverändert.
	var factor := tier_face_factor(tier)
	if factor > 1.0:
		for i in faces.size():
			faces[i] = _scaled_face(faces[i], factor)
	def.faces = faces
	def.style_id = t["style_id"]
	def.display_name = t["name"]
	return def

## Eine Seite auf den Stufen-Rahmen heben. Der Faktor gibt den Rahmen, die Streuung
## bricht die runden Zahlen auf; kleiner als vorher wird eine Seite nie.
static func _scaled_face(value: int, factor: float) -> int:
	var grown := float(value) * factor
	return maxi(value, int(round(grown + randf_range(-FACE_JITTER, FACE_JITTER) * grown)))

## Würfelt die Essenz eines Angebots-Würfels aus ("" = essenzlos). Schwarzmarkt-
## Essenzen liegen NIE im normalen Handel; Unikate nur einzeln und nur, solange
## der Spieler keins besitzt (dieselbe Ausschluss-Regel wie bei den Charms).
## guaranteed überspringt den Chancen-Wurf (Prämien-Würfel tragen immer eine
## Essenz). Die Unikat-Sperre gilt weiter - läuft der Topf dadurch
## leer, rückt ein NICHT-Unikat nach, statt den Würfel essenzlos zu lassen.
## chance/boost: die Essenz-Regel des Ladens (Seelenmarkt, Seelenlos); boost hebt das
## Gewicht jeder Essenz über "häufig".
static func roll_essence(owned_essences: Array[String] = [], allow_unique: bool = true,
		guaranteed: bool = false, chance: float = ESSENCE_CHANCE, boost: float = 1.0) -> String:
	if not guaranteed and randf() >= chance:
		return ""
	var pool: Array[Essence] = []
	for essence in Essence.tradeable():
		if essence.unique and (not allow_unique or owned_essences.has(essence.id)):
			continue
		pool.append(essence)
	if pool.is_empty() and guaranteed:
		for essence in Essence.tradeable():
			if not essence.unique:
				pool.append(essence)
	if pool.is_empty():
		return ""
	var total := 0.0
	for candidate in pool:
		total += _essence_weight(candidate, boost)
	var pick := randf() * total
	for candidate in pool:
		pick -= _essence_weight(candidate, boost)
		if pick < 0.0:
			return candidate.id
	return pool[pool.size() - 1].id

static func _essence_weight(essence: Essence, boost: float) -> float:
	var weight := float(ESSENCE_RARITY_WEIGHTS.get(essence.rarity, 1))
	return weight * boost if essence.rarity != Essence.Rarity.COMMON else weight

# --- ESSENZ-PAKETE ---------------------------------------------------------------------

## Die Seltenheiten der Optionen eines Essenz-Pakets: eine in der Seltenheit des Pakets, zwei
## höchstens so selten; im Hinterzimmer keine unter selten.
static func soul_pack_rarities(card_pack: CardPack, rng: RandomNumberGenerator = null) -> Array[int]:
	var out: Array[int] = []
	for i in CardPack.OPTIONS:
		if i == 0:
			out.append(card_pack.rarity)
		else:
			out.append(_roll_rarity(int(Essence.Rarity.RARE if card_pack.secret else Essence.Rarity.COMMON), card_pack.rarity, rng))
	return out

## Die drei Essenz-Karten eines Essenz-Pakets: ohne Dublette, kein Unikat aus owned und
## keines zweimal; die versprochene (sure) nimmt einen der Plätze. owned = GameRun.owned_essence_ids (Würfel UND Karten).
static func roll_soul_cards(card_pack: CardPack, owned: Array[String],
		rng: RandomNumberGenerator = null, paths := {}) -> Array[Pack]:
	var out: Array[Pack] = []
	if card_pack == null:
		return out
	var chosen: Array[String] = []
	var floor_rarity := int(Essence.Rarity.RARE) if card_pack.secret else int(Essence.Rarity.COMMON)
	var rarities := soul_pack_rarities(card_pack, rng)
	var promised := Essence.by_id(card_pack.sure) if card_pack.sure != "" else null
	if promised != null and not (promised.unique and owned.has(promised.id)):
		# Trägt sie nicht die Seltenheit des Pakets, bleibt deren sicherer Platz bestehen.
		rarities.remove_at(0 if int(promised.rarity) == card_pack.rarity else rarities.size() - 1)
		chosen.append(promised.id)
	for rarity in rarities:
		var soul := _soul_for(rarity, floor_rarity, card_pack.secret, owned, chosen, rng, paths)
		if soul != "":
			chosen.append(soul)
	for soul in chosen:
		out.append(Pack.essence_card(soul))
	return CardPack.shuffled(out, rng)

## Eine handelbare Essenz GENAU dieser Seltenheit, kein Unikat aus owned ("" = keine); Ausgebautes fällt öfter.
static func roll_tradeable_soul(owned: Array[String], rarity: int,
		rng: RandomNumberGenerator = null, paths := {}) -> String:
	var pool: Array[Essence] = []
	for essence in Essence.tradeable():
		if int(essence.rarity) == rarity and not (essence.unique and owned.has(essence.id)):
			pool.append(essence)
	if pool.is_empty():
		return ""
	var drawn := CardPack.pulled(pool, ItemPath.ESSENCE, paths)
	return (drawn[mini(int(_unit(rng) * drawn.size()), drawn.size() - 1)] as Essence).id

## Eine Essenz dieser Seltenheit; leer weicht sie nach unten bis floor, dann nach oben aus.
static func _soul_for(rarity: int, floor_rarity: int, secret: bool, taken: Array[String],
		chosen: Array[String], rng: RandomNumberGenerator, paths := {}) -> String:
	var order: Array[int] = []
	for r in range(rarity, floor_rarity - 1, -1):
		order.append(r)
	for r in range(rarity + 1, int(Essence.Rarity.LEGENDARY) + 1):
		order.append(r)
	for r in order:
		var pool: Array[Essence] = []
		for essence in (Essence.all() if secret else Essence.tradeable()):
			if int(essence.rarity) != r or chosen.has(essence.id):
				continue
			if essence.unique and taken.has(essence.id):
				continue
			pool.append(essence)
		if not pool.is_empty():
			var drawn := CardPack.pulled(pool, ItemPath.ESSENCE, paths)
			return (drawn[mini(int(_unit(rng) * drawn.size()), drawn.size() - 1)] as Essence).id
	return ""

## Eine Seltenheit nach ESSENCE_RARITY_WEIGHTS zwischen least und most.
static func _roll_rarity(least: int, most: int, rng: RandomNumberGenerator) -> int:
	var total := 0.0
	for rarity in range(least, most + 1):
		total += float(ESSENCE_RARITY_WEIGHTS[rarity])
	var pick := _unit(rng) * total
	for rarity in range(least, most + 1):
		pick -= float(ESSENCE_RARITY_WEIGHTS[rarity])
		if pick < 0.0:
			return rarity
	return most

static func _unit(rng: RandomNumberGenerator) -> float:
	return rng.randf() if rng != null else randf()
