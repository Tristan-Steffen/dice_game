class_name GameRun
extends RefCounted
## Persistenter Zustand eines Spiellaufs: Geld, Würfel-Pool, Charms, Gravuren,
## Rundenfortschritt. Reine Daten + Ökonomie, keine Nodes; UI mutiert den
## Zustand nur über die Methoden hier und hört auf die Signale.

signal money_changed(money: int)
signal charms_changed
signal packs_changed
## Die Steckplätze einer Kombination haben sich geändert (Einbau, Umstecken,
## Stilllegung). Brücken lesen den Nachbarn - Anzeigen frischen darum alle auf.
signal combo_parts_changed(combo_key: String)
signal pending_parts_changed
signal side_bets_changed
signal clauses_changed
## Ein Pool-Würfel hat seinen Inhalt geändert (Kauf, Paket, Gravur, Nehmen-
## Effekt, Testmodus). EINZIGER Auffrischungs-Weg der Würfel-Anzeigen: die Trays,
## die Grubenwürfel und die Gravur-Station hängen alle hier - Instanzen werden
## NIE getauscht (become), also reicht ein Signal ohne Index.
signal pool_changed
signal energy_changed(value: int)
signal secret_stock_changed
signal projectors_changed
## Die Serie der Werkbank hat sich geändert (Prägen, Slots, verbrauchte Karten).
signal press_changed
## Topf: Inhalt, Reihe, nächste Ware oder gezahlte Balken haben sich geändert.
signal pot_changed
## Etappe, Boss-Angebot oder Boss-Runde haben sich geändert.
signal leg_changed
## Expansions und Patches (Welle 2).
signal expansions_changed

## Vier Blöcke zu BLOCK_SIZE: eine Runde hat vier Hände.
const POOL_SIZE := 24
## Je PROJEKTOR ein Charm-Platz; jeder hängt an einem der USB-Ports des Tisches.
const START_PROJECTORS := 3
const MAX_PROJECTORS := 10
## ⚡-Preis je Projektor im Schwarzmarkt: Schritt × (schon dazugekommene + 1).
const PROJECTOR_PRICE_STEP := 5
const SECRET_PROJECTOR_CHANCE := 0.15
## Statisch, damit Tests die Auslage festhalten können.
static var secret_projector_chance := SECRET_PROJECTOR_CHANCE
const BASE_GOAL := 200
## Blind-Kurve: Wachstum beim Eintritt in eine normale Runde = BASE + STEP × (leg_round − 1).
const BLIND_GROWTH_BASE := 0.37
const BLIND_GROWTH_STEP := 0.05
## Gerundet wird nur das Ziel (abwärts auf Vielfache davon), nie der Akkumulator.
const BLIND_ROUNDING := 5
## Eine Etappe: so viele normale Runden, dann bietet sich der Boss an.
const LEG_ROUNDS := 2
## Der fünfte Boss gewinnt den Lauf; danach geht es nur im Endlos-Modus weiter.
const BOSS_COUNT := 5
## Endlos: jede Etappe nach dem Sieg legt so viel aufs Wachstum jeder Runde (Etappe k: k × Schritt). [U]
const ENDLESS_GROWTH_STEP := 0.10
## Boss-Ziel in Vielfachen des UNGERUNDETEN Blinds; Hohe Erwartungen verdoppelt es.
const BOSS_GOAL_FACTOR := 2.5
const BOSS_HIGH_GOAL_FACTOR := 5.0
## Der Boss-Sieg zahlt so viel Wert in den Topf (× Inkrement, ohne Zufall). [U]
const BOSS_POT_GEMS := 150
## AUFSCHIEBEN trägt Deals: Vorschuß (Gems sofort) und Hebel (Gems dieser Runde ×M).
const DEAL_ADVANCE := "advance"
const DEAL_LEVER := "lever"
const DEAL_OFFER_COUNT := 2
## Vorschuß: BASE + STEP je früherem Aufschub der Etappe, ±JITTER, × Inkrement. [U]
const DEAL_GEMS_BASE := 400
const DEAL_GEMS_STEP := 200
const DEAL_GEMS_JITTER := 0.1
## Hebel: BASE + früherer Aufschübe der Etappe. [U]
const DEAL_MULT_BASE := 3
## Laufwerte: typische Rundenpunkte über so viele Runden, der Trend über so viele.
const SCORE_WINDOW := 3
const TREND_WINDOW := 4

## Überladung: Stufe 1 ist der Blind, Stufe 2 ein halber, danach verdoppelt sich der Balken.
## Der Punktestand ist kumulativ, die Zahl der Balken nach oben offen.
## Deckel der Balken (Schleifen-Sicherung); auch INF-Punkte füllen nur so viele.
const STAGE_GUARD := 40
## Punkte sind float bis ~1.8e308, darüber INF; Mittelwerte klemmen auf das Endliche.
const MAX_FINITE_POINTS := 1.0e308
## Der Blind bleibt int: geklemmt, ehe er int64 sprengt.
const MAX_BLIND := 1.0e18
## Geld einer geschafften Runde und je Balken über dem Blind. [V]
const ROUND_CLEAR_MONEY := 10
const OVERCHARGE_MONEY := 5
## Energie einer geschafften Runde und je Balken über dem Blind (ungewichtet, auch im Boss).
const ROUND_CLEAR_ENERGY := 1
const OVERCHARGE_ENERGY := 1
const BOSS_OVERCHARGE_WEIGHT := 2

## FORTSCHRITTSSTUFE: aus der Rundenzahl gerechnet (progress_tier). Sie trägt jede
## Leiter, die mit dem Lauf wächst - Laden, Wetten, Börse.
const ROUNDS_PER_TIER := 3
const TIER_MAX := 10

## Feste Shop-Platzzahlen: drei Charms und vier Paket-Plätze in festen Bahnen
## (SHOP_PACK_LANES). Mit der Stufe wächst nur die Qualität.
const SHOP_CHARM_SLOTS := 3
const SHOP_PACK_PLACES := 4

## LADENSTUFE: 1 + so viel je geschlagenem Boss (shop_tier), also 1, 3, 5, 7, 9 im Lauf, 10 im
## Endlos-Modus. Jeder Boss-Sieg schaltet eine der Schwellen frei. Ungemessen.
const SHOP_TIERS_PER_BOSS := 2

## Ab dieser Ladenstufe führt auch das normale Regal Sonderposten - vorher
## gibt es sie einzig im Hinterzimmer.
const SHOP_SPECIAL_TIER := 5
## Chance je Auslage, dass einer dabei ist: es gilt die höchste erreichte Stufe.
const SHOP_SPECIAL_CHANCE := {5: 0.25, 7: 0.4, 9: 0.55}

## Schwellen der Ladenstufe.
const TIER_RARITY_UNCOMMON := 3
const TIER_RARITY_RARE := 7
const TIER_CHEAP_FLIP := 9    # halbierte Nachschub-Gebühr
const TIER_RARITY_LEGENDARY := 10

var money: int = 0:
	set(value):
		money = value
		money_changed.emit(money)

var round_number: int = 1
var round_goal: int = BASE_GOAL
## Der Blind ungerundet - Wachstum und dauerhafte Hebungen multiplizieren HIER.
var blind_value: float = float(BASE_GOAL)
## Wirklich gespielter Blind je geschaffter Runde (Index = Runde − 1) für den Fahrplan.
var blind_history: Array[int] = []
## Erreichte Punkte je BEENDETER Runde, Index wie blind_history.
var round_scores: Array[float] = []
## Punkte der laufenden Runde - die EINE Quelle; scene_root bucht seine Hände hierher.
var round_points: float = 0.0
## Höchste Punktzahl einer einzelnen Hand im Lauf.
var best_hand: float = 0.0

## Wirkende Boss-Kondition als {id, round}; sie wirkt nur in ihrer Runde.
var active_clauses: Array[Dictionary] = []

# --- Rundenfolge: Etappen zu LEG_ROUNDS Runden, dann der Boss auf Ansage ---
var bosses_beaten := 0
## Normale Runde in der Etappe (1..); Boss-Runden zählen nicht.
var leg_round := 1
## Aufschübe der laufenden Etappe.
var postponed := 0
## Nach dem Sieg weitergespielt: Bosse ohne Ende, der Blind wächst immer schneller.
var endless := false
## Das liegende Angebot {clause, goal, deals: [{kind, gems | mult}]}; leer = keins.
var boss_offer: Dictionary = {}
## Die laufende Runde ist eine angenommene Boss-Runde.
var in_boss_round := false
## Kondition der laufenden Boss-Runde ("" = keine).
var boss_clause := ""
## Nie zweimal hintereinander dieselbe Kondition.
var last_boss_clause := ""
## Der Lohn der laufenden Boss-Runde ist gebucht.
var boss_paid := false

# --- Der Topf ---
var pot := Pot.new()
## Höchste Überladung, die in dieser Runde schon eingezahlt hat.
var bars_paid := 0
## Schornsteinfeger: der punktfreie erste Fumble dieser Runde ist verbraucht.
var chimney_used_this_round := false

## Gedrosselte Kombinationen dieser Runde (leer = keine); nur Allrounder und
## Standardprotokoll lassen sie mit jeder genommenen Hand wachsen.
var throttled_combos: Array[String] = []

## Immer genau POOL_SIZE Einträge, jeder eine EIGENE DieDefinition-Instanz,
## damit eine Ätzung nie mehrere Würfel zugleich verändert.
var owned_pool: Array[DieDefinition] = []
var owned_charms: Array[Charm] = []
## Versiegelte Pakete im Werkstatt-Lager; sie warten dort beliebig lange. Eine
## Aufwertung existiert nur SO oder angewendet - einen losen Vorrat gibt es nicht.
## Es faßt STORE_CAPACITY; was nicht paßt, wartet in store_waiting.
var owned_packs: Array[Pack] = []
## Laufende Paket-Nummer: _stash_pack stempelt sie beim Einlagern. An ihr hängen
## Lager-Platz, Vormerkung und Körper - Indizes brechen beim Umsortieren.
var pack_serial: int = 0
## Platzierte Nebenwetten der kommenden Runde; am Rundenende geprüft und geleert.
var active_side_bets: Array[SideBet] = []
## Steckplätze je Kombination (Key -> Array aus ComboPart oder null, Länge =
## socket_count). Gelesen wird über parts_of, geschrieben nur hier.
var combo_parts: Dictionary = {}
## Gekaufte oder gewonnene Module, die noch ihren Steckplatz suchen (die Strecke bis
## zur Wahl, kein Lager).
var pending_parts: Array[ComboPart] = []

# Zustand der Effektkatalog-Charms:
## Echte Fumbles des Laufs (sinkt nie) und der laufenden Etappe.
var farkle_count: int = 0
var leg_fumbles: int = 0
var lumpensammler_value: int = 0  # Glückszahl, je Runde neu (0 = kein Lumpensammler)
var old_penny_payouts: int = 0  # Glücksgroschen: wächst erst NACH jeder Auszahlung
## Rampenlicht: die hervorgehobene Kombination dieser Runde ("" = keine) und ob
## sie schon kassiert wurde - je Runde höchstens EIN Wachstum.
var spotlight_combo: String = ""
var spotlight_claimed_this_round: bool = false
## Dauerhaftes Wachstum je Kombination (key -> Vector2i(Basispunkte, Mult)).
var combo_growth: Dictionary = {}
const SPOTLIGHT_POINTS := 5
const SPOTLIGHT_MULT := 1

## Speicher der Phosphoreszenz je Würfel-Exemplar (Instanz-id des DieDefinition):
## Basispunkte, und unter der Leuchtstoffröhre auch der Mult. Beide SAMMELN über
## den ganzen Run - sie sterben erst mit dem Run, nicht mit der Runde.
var essence_phosphor_store: Dictionary = {}
var essence_phosphor_mult: Dictionary = {}
## Auslösungen und Krits der bisherigen Hände DIESER Runde - Dunkelkammer und
## Gewitterfront schleppen sie in die nächste Hand mit.
var round_trigger_count: int = 0
var round_crit_count: int = 0
## Fumbles dieser Runde (Vulkanblitz) und der RUN-lange Zähler der Fumbles, bei
## denen ein Vulkanblitz in der Grube lag. Der zweite wird immer mitgeführt; ob
## er zählt, entscheidet allein die Aschewolke.
var round_fumbles: int = 0
var ash_fumbles: int = 0
## Materiallose Würfel, die diese Runde schon gewertet haben (Neonmarker).
var round_bare_dice: int = 0

static func new_run() -> GameRun:
	var run := GameRun.new()
	for i in POOL_SIZE:
		run.owned_pool.append(DieDefinition.standard())
	run._roll_secret_stock()  # der Schwarzmarkt steht ab Runde 1 offen
	return run

## Wirkende Charm-ids für Wertungen: Totems (Papagei/Echo) liefern die id ihres
## Nachbarn statt der eigenen; ein Totem auf Totem/Leere bleibt wirkungslos.
func charm_ids() -> Array[String]:
	var ids: Array[String] = []
	for entry in _resolved_charms():
		ids.append(entry["id"])
	return ids

## Besitz-Slot je Position aus charm_ids(). Ein Totem ohne Nachbarn fällt aus
## der Wirkungsliste heraus, dadurch verschieben sich die Positionen gegen die
## Besitz-Slots - wer einen Charm ANZEIGEN will (Vitrine, Dock-Pad), muss
## hierüber umrechnen.
func charm_slots() -> Array[int]:
	var slots: Array[int] = []
	for entry in _resolved_charms():
		slots.append(int(entry["slot"]))
	return slots

## Wirkende Charms als {id, slot}: ein Totem übernimmt die WIRKUNG des Nachbarn,
## behält aber SEINEN Besitz-Slot - dort steht seine Vitrine.
func _resolved_charms() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for i in owned_charms.size():
		var charm_id := owned_charms[i].id
		match charm_id:
			Charm.PARROT_TOTEM:
				charm_id = _neighbor_id(i - 1)
			Charm.ECHO_TOTEM:
				charm_id = _neighbor_id(i + 1)
		if charm_id != "":
			result.append({"id": charm_id, "slot": i})
	return result

## Rohe ids ohne Totem-Auflösung - für Besitz-Prüfungen und Anzeige.
func owned_charm_ids() -> Array[String]:
	var ids: Array[String] = []
	for charm in owned_charms:
		ids.append(charm.id)
	return ids

func _neighbor_id(index: int) -> String:
	if index < 0 or index >= owned_charms.size():
		return ""
	var neighbor_id := owned_charms[index].id
	if neighbor_id == Charm.PARROT_TOTEM or neighbor_id == Charm.ECHO_TOTEM:
		return ""  # Totems kopieren keine Totems
	return neighbor_id

## Jede Geld-Buchung des Laufs.
func add_money(amount: int) -> void:
	money += amount
	_check_wraparound()

## Rücknahme einer AUSGABE (Kleingedrucktes): keine Einnahme.
func refund_money(amount: int) -> void:
	money += maxi(0, amount)

# --- Kaufkraft: der EINE Weg jeder Kauf-Prüfung (Overflow hängt hier ein) ---

## Schuldenrahmen in Dollar (0 = keine Schulden erlaubt).
func credit_limit() -> int:
	return rig.credit_limit()

func can_afford(price: int) -> bool:
	return money - maxi(price, 0) >= -credit_limit()

# --- Fortschrittsstufe ---------------------------------------------------------

## 1..TIER_MAX aus der Rundenzahl: eine Stufe je ROUNDS_PER_TIER Runden.
func progress_tier() -> int:
	return tier_for_round(round_number)

static func tier_for_round(round_n: int) -> int:
	return clampi(1 + (round_n - 1) / ROUNDS_PER_TIER, 1, TIER_MAX)

func fumble_hint() -> String:
	var lines := fumble_readers()
	var head := "%d in dieser Etappe." % leg_fumbles
	if lines.is_empty():
		return head + " Noch liest nichts den Zähler."
	var nl := String.chr(10)
	return head + nl + nl.join(lines)

## --- Aus der Fortschrittsstufe abgeleitete Leitern ----------------------------
## Alles läuft über diese Abfragen, damit Aufrufer nie rohe Stufen vergleichen.

## Halbierte Nachschub-Gebühr ab TIER_CHEAP_FLIP (stapelt mit dem Wechselgeld-Charm).
func shop_flip_fee_factor() -> float:
	return 0.5 if shop_tier() >= TIER_CHEAP_FLIP else 1.0

## Die Stufe, mit der der LADEN würfelt (Seltenheit, Sonderposten, Nachschub-Gebühr): sie
## folgt den Bossen, nicht den Runden.
func shop_tier() -> int:
	return clampi(1 + SHOP_TIERS_PER_BOSS * bosses_beaten, 1, TIER_MAX)

## Ob ein Paket-Platz belegt wird.
func shop_seat_offered(seat: int) -> bool:
	return seat >= 0 and seat < SHOP_PACK_PLACES

## Die Bahn (LANE_*) eines Paket-Platzes - fest, nie gewürfelt.
static func shop_pack_kind_for(seat: int) -> int:
	return SHOP_PACK_LANES[clampi(seat, 0, SHOP_PACK_LANES.size() - 1)]

## Raritäts-Stufe der Shop-Ware: 0 keine, 1 ungewöhnlich, 2 selten, 3 legendär.
## Steuert den garantierten Premium-Charm + die Gravur-Mindestrarität.
func shop_rarity_tier() -> int:
	var tier := shop_tier()
	if tier >= TIER_RARITY_LEGENDARY:
		return 3
	if tier >= TIER_RARITY_RARE:
		return 2
	if tier >= TIER_RARITY_UNCOMMON:
		return 1
	return 0

func shop_charm_slots() -> int:
	return SHOP_CHARM_SLOTS

func shop_pack_places() -> int:
	return SHOP_PACK_PLACES

## Chance auf EINEN Sonderposten in der Auslage (0 = keiner). Höchstens einer je
## Doppelseite: er ersetzt einen zufälligen Paket-Platz, statt einen dazuzustellen.
func shop_special_chance() -> float:
	var tier := shop_tier()
	var chance := 0.0
	for step: int in SHOP_SPECIAL_CHANCE:
		if tier >= step:
			chance = maxf(chance, float(SHOP_SPECIAL_CHANCE[step]))
	return chance

## Debug-Lieferung: count Regal-Karten je Sorte (Zahl, Material), gewürfelt wie
## aus Laden-Paketen auf dieser Fortschrittsstufe. Bucht nichts.
static func debug_cards(count: int, tier: int,
		rng: RandomNumberGenerator = null) -> Array[Pack]:
	tier = clampi(tier, 1, TIER_MAX)
	var out: Array[Pack] = []
	for sort in [CardPack.SORT_NUMBER, CardPack.SORT_MATERIAL]:
		for i in count:
			var pack := CardPack.roll_shop(sort, tier, rng)
			out.append(Pack.by_type(String(CardPack.SORT_TYPES[sort]), pack.rarity, rng))
	return out

## Boss geschafft (Buchung vor dem Licht): die Kondition verfällt, verkaufte Schubfächer füllen
## sich nach, der Topf bekommt boss_pot_value() und wartet danach aufs
## Nehmen (pot_payout_pending samt den gewürfelten pot_prizes; das Live-System sperrt nur die Gems,
## die Beute geht immer an den Spieler). {receipt, prizes, loot, won: Lauf gewonnen}.
func grant_boss_reward(rng: RandomNumberGenerator = null) -> Dictionary:
	if not in_boss_round or boss_paid:
		return {}
	boss_paid = true
	restock_sold_secret_offers()
	settle_clauses()
	var receipt := pot.deposit_value(boss_pot_value(), rng)
	bosses_beaten += 1
	_open_boss_bay()
	rig.new_leg()
	_roll_rig_offers(rng)
	var locked := rig.pot_locked() != ""
	pot_prizes = ([] as Array[Dictionary]) if locked else PotPrize.roll(self, pot.value_with(rig.take_bonus()), rng)
	pot_payout_pending = not locked or not pot.loot.is_empty()
	pot_changed.emit()
	leg_changed.emit()
	return {"receipt": receipt, "prizes": pot_prizes.duplicate(), "loot": pot.loot.duplicate(),
		"won": victory_pending()}

## Kauft einen Charm - der Preis wird nur fällig, wenn der Dock ihn auch aufnimmt.
func purchase_charm(charm: Charm, price: int) -> bool:
	if charms_full():
		return false
	add_money(-price)
	return _grant_charm(charm)

## Was der TAUSCH gegen den Charm auf Platz index kostet: Preis minus dessen Verkaufswert
## (negativ = es kommt Geld heraus).
func charm_swap_cost(index: int, price: int) -> int:
	return price - charm_sell_value(index)

func can_swap_charm(index: int, price: int) -> bool:
	return index >= 0 and index < owned_charms.size() and owned_charms.size() <= charm_capacity() \
		and can_afford(charm_swap_cost(index, price))

## TAUSCH am vollen Dock: der alte Charm geht zum Verkaufswert, der neue kommt. Alles oder nichts;
## price ist der gezeigte Preis, auch wenn mit dem alten ein Rabatt geht.
func swap_charm(index: int, charm: Charm, price: int) -> bool:
	if charm == null or not can_swap_charm(index, price):
		return false
	sell_charm(index)
	return purchase_charm(charm, price)

var projectors: int = START_PROJECTORS

func charm_capacity() -> int:
	return projectors

## Sind alle Projektoren belegt, gibt es KEINE Warteschlange - ein weiterer Charm ist
## nicht kaufbar.
func charms_full() -> bool:
	return owned_charms.size() >= charm_capacity()

## -1 = alle Ports belegt.
func projector_price() -> int:
	if projectors >= MAX_PROJECTORS:
		return -1
	return PROJECTOR_PRICE_STEP * (projectors - START_PROJECTORS + 1)

func _add_projector() -> void:
	projectors += 1
	projectors_changed.emit()
	charms_changed.emit()  # ein Platz ist frei geworden: Läden und Reihe ziehen nach

## Einziger Einzug eines Charms - Laden wie Schwarzmarkt gehen hier durch, damit
## der Sonderfall Lumpensammler (Glückszahl sofort würfeln) nie auseinanderläuft.
## false = der Dock ist voll, der Charm ist NICHT eingezogen.
func _grant_charm(charm: Charm) -> bool:
	if charms_full():
		return false
	owned_charms.append(charm)
	if charm.id == Charm.RAG_COLLECTOR:
		_roll_lumpensammler_value()
	charms_changed.emit()
	return true

## Reihenfolge ist spielrelevant: Totems kopieren Nachbarn, sie bestimmt die
## Tisch-Plätze (CharmRowView).
func move_charm(from_index: int, to_index: int) -> void:
	if from_index == to_index \
			or from_index < 0 or from_index >= owned_charms.size() \
			or to_index < 0 or to_index >= owned_charms.size():
		return
	var fixed: Array[int] = []
	var order := _order_around(owned_charms.size(), from_index, to_index, fixed)
	if order.is_empty():
		return
	var next: Array[Charm] = []
	for i in order:
		next.append(owned_charms[i])
	owned_charms.assign(next)
	charms_changed.emit()

## Effektiver Verkaufserlös des Charms auf Platz index (Basis + Charm-Boni).
func charm_sell_value(index: int) -> int:
	if index < 0 or index >= owned_charms.size():
		return 0
	return CharmEffects.charm_sell_value(owned_charms[index].sell_value, charm_ids())

## Verkauft den Charm auf Platz index: entfernt ihn, Erlös aufs Konto.
func sell_charm(index: int) -> void:
	if index < 0 or index >= owned_charms.size():
		return
	var value := charm_sell_value(index)
	owned_charms.remove_at(index)
	add_money(value)
	charms_changed.emit()

# --- Pakete (Kauf im Laden, Öffnen in der Werkstatt) --------------------------

## Legt ein Fixinhalt-Paket mit genau dieser Gravur ins Lager - der Weg jeder
## Quelle, die eine Gravur schenkt.
func grant_engraving_pack(engraving: Engraving) -> Pack:
	if engraving == null:
		return null
	return grant_pack(Pack.fixed_engraving_pack(engraving))

## Fixinhalt-Paket zur Material-Gravur eines Materials. Liefert das Paket - die
## Zeremonien zielen ihre Kometen auf seine uid.
func grant_material_pack(material: DieMaterial) -> Pack:
	if material == null:
		return null
	return grant_engraving_pack(Engraving.material_engraving(material,
		Engraving.MATERIAL_RARITY.get(material.id, Engraving.Rarity.UNCOMMON)))

## Kauft ein versiegeltes Paket. Erst zahlen, dann würfelt das Kleingedruckte auf
## volle Rückerstattung - in dieser Reihenfolge, damit eine knappe Börse den Kauf
## weiter sperrt und der Erstattungswurf nie im Preis mitgerechnet wird. Liefert
## das zurückgegebene Geld (0 = keins); rng injizierbar, damit ein Test beide
## Ausgänge erzwingt.
func purchase_pack(pack: Pack, price: int, rng: RandomNumberGenerator = null) -> int:
	if pack == null or store_full():
		return -1  # nichts gebucht
	add_money(-price)
	grant_pack(pack)
	var chance := CharmEffects.pack_refund_chance(charm_ids())
	if price <= 0 or chance <= 0.0:
		return 0  # erst prüfen, dann würfeln: ohne Charm wird gar nicht gezogen
	if (rng.randf() if rng != null else randf()) >= chance:
		return 0
	refund_money(price)
	return price

## Was das Kleingedruckte beim letzten Paket-Kauf zurückgab (0 = nichts).
var last_card_pack_refund := 0

# --- Die PAKET-AUSWAHL -------------------------------------------------------------
# Ein Paket wird beim ÖFFNEN gewürfelt: Optionen und Zahl der Wahlen
# stehen ab da fest (Buchung vor dem Licht). Gebucht wird jede Wahl beim Bestätigen.

## Geöffnete Pakete, die noch auf ihre Wahl warten - eines nach dem anderen.
var pending_pack_choices: Array[PackChoice] = []
## In dieser Runde geöffnete Pakete.
var packs_opened_this_round: int = 0
## Neu gemischt (Charm): der Gratis-Neuwurf dieser Runde ist verbraucht.
var free_reshuffle_used_this_round: bool = false
## Neu mischen kostet so viel ⚡.
const PACK_RESHUFFLE_ENERGY := 1
## Sammelalbum: so viel Geld je geöffnetem Paket und Kopie.
const ALBUM_MONEY := 1

## Kauft ein KARTEN-PAKET (auch das Seelen-Paket): zahlen, Kleingedrucktes würfeln, sofort
## ÖFFNEN. null = nichts gebucht (auch bei vollem Lager).
func purchase_card_pack(card_pack: CardPack, price: int,
		rng: RandomNumberGenerator = null) -> PackChoice:
	if store_full():
		last_card_pack_refund = 0
		return null
	return _purchase_open(card_pack, price, rng)

# --- Das LAGER faßt STORE_CAPACITY Stempel ------------------------------------------
# Gemeinsame Plätze für jede Karte; eine offene Karten-/Seelen-Wahl und eine laufende Wette mit
# Karten-Lohn reservieren je einen. Freie Quellen (Charms, Boss-Prämie, Erstattung) legen
# trotzdem ein - Wegwerfen gibt es nicht.

const STORE_CAPACITY := 49
## Freie Lieferungen am vollen Lager (älteste zuerst); sie zählen nicht als Reservierung und
## rücken nach, sobald ein Platz frei wird (_admit_waiting).
var store_waiting: Array[Pack] = []
signal store_admitted(uid: int)

func store_waiting_count() -> int:
	return store_waiting.size()

## Nimmt diese Ware einen Platz im Lager (einzelne Karte, Karten- oder Seelen-Paket)?
static func takes_store_place(ware: Resource) -> bool:
	return ware is Pack or ware is CardPack

## Reservierte Plätze: offene Karten-Wahlen und laufende Wetten mit Karten-Lohn.
func store_reserved() -> int:
	var count := 0
	for choice in pending_pack_choices:
		if choice != null and choice.pack is CardPack:
			count += choice.picks
	for bet in active_side_bets:
		if bet.needs_store_place():
			count += 1
	return count

## Freie Plätze nach Bestand und Reservierungen.
func store_free() -> int:
	return maxi(0, STORE_CAPACITY - owned_packs.size() - store_reserved())

func store_full() -> bool:
	return store_free() < 1

## Altname: das Lager ist voll.
func packs_full() -> bool:
	return store_full()

func _purchase_open(pack: Resource, price: int, rng: RandomNumberGenerator) -> PackChoice:
	last_card_pack_refund = 0
	if pack == null:
		return null
	add_money(-price)
	_roll_purchase_refund(price, rng)
	return _open_pack(pack.duplicate(), false, rng)

## Das Kleingedruckte: volle Erstattung mit einer Chance (gemerkt in last_card_pack_refund).
func _roll_purchase_refund(price: int, rng: RandomNumberGenerator) -> void:
	var chance := CharmEffects.pack_refund_chance(charm_ids())
	if price > 0 and chance > 0.0 and (rng.randf() if rng != null else randf()) < chance:
		refund_money(price)
		last_card_pack_refund = price

## Kauft ein MODUL-PAKET: zahlen, drei Module würfeln - ALLE fallen nach pending_parts -,
## und genau eines darf EINGEBAUT werden (module_keeps; der Rest verfällt mit dem Beutel).
## Leer = nichts gekauft.
func purchase_module_pack(module_pack: ModulePack, price: int,
		rng: RandomNumberGenerator = null) -> Array[ComboPart]:
	var out: Array[ComboPart] = []
	last_card_pack_refund = 0
	if module_pack == null:
		return out
	add_money(-price)
	_roll_purchase_refund(price, rng)
	_note_pack_opened()
	for part in ModulePack.roll_contents(module_pack, PackChoice.OPTIONS, rng):
		stash_part(part, true)
		out.append(pending_parts[pending_parts.size() - 1])
	module_keeps += mini(PackChoice.PICKS, out.size())
	return out

## Wie viele Paket-Module noch EINGEBAUT werden dürfen (die Würfe aller offenen Beutel).
var module_keeps := 0
## Was der letzte Einbau verfallen ließ (der Wurf ist aufgebraucht) - für die Zeremonie.
var last_lapsed_parts: Array[ComboPart] = []

## Jedes geöffnete Paket zählt, auch das Modul-Paket; das Sammelalbum zahlt je Paket.
func _note_pack_opened() -> void:
	packs_opened_this_round += 1
	var album := charm_ids().count(Charm.ALBUM)
	if album > 0:
		add_money(ALBUM_MONEY * album)

# --- Die PAKET-ARTEN ---------------------------------------------------------------

const LANE_NUMBERS := 0
const LANE_EXTRA := 1
const LANE_SOULS := 2
const LANE_MODULES := 3
## Die festen Bahnen der Paket-Plätze, von links: Zahlen, Material oder Sonder, Seelen, Module.
const SHOP_PACK_LANES: Array[int] = [LANE_NUMBERS, LANE_EXTRA, LANE_SOULS, LANE_MODULES]

## Die Art eines Pakets (LANE_*).
static func pack_kind_of(pack: Resource) -> int:
	if pack is CardPack and (pack as CardPack).is_soul():
		return LANE_SOULS
	if pack is ModulePack:
		return LANE_MODULES
	if pack is CardPack and (pack as CardPack).sort == CardPack.SORT_NUMBER:
		return LANE_NUMBERS
	return LANE_EXTRA

## Ein Gewinn-Paket öffnet sofort.
func _award_pack(pack: Resource, rng: RandomNumberGenerator) -> PackChoice:
	if pack == null:
		return null
	return _open_pack(pack, true, rng)

## Öffnet ein Paket in die Warteschlange der Auswahl.
func _open_pack(pack: Resource, from_bet: bool, rng: RandomNumberGenerator) -> PackChoice:
	var choice := PackChoice.new()
	choice.pack = pack
	choice.from_bet = from_bet
	choice.options = _roll_pack_options(pack, rng)
	choice.picks = mini(PackChoice.PICKS, choice.options.size())
	return _queue_opened(choice)

func _queue_opened(choice: PackChoice) -> PackChoice:
	_note_pack_opened()
	pending_pack_choices.append(choice)
	return choice

## Die Optionen eines KARTEN-Pakets nach seiner Sorte. Seelen-Pakete würfelt DiceOffer:
## ohne Unikat im Besitz.
func _roll_pack_options(pack: Resource, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	if not (pack is CardPack):
		return out
	var card_pack := pack as CardPack
	if card_pack.is_soul():
		out.append_array(DiceOffer.roll_soul_cards(card_pack, owned_essence_ids(), rng))
	else:
		out.append_array(CardPack.roll_contents(card_pack, rng))
	return out

## Die Auswahl, die gerade dran ist (null = keine).
func current_pack_choice() -> PackChoice:
	return pending_pack_choices[0] if not pending_pack_choices.is_empty() else null

## Was Neu mischen gerade kostet (0 = gratis, -1 = nicht mehr erlaubt).
func pack_reshuffle_cost(choice: PackChoice) -> int:
	if choice == null or choice.rerolled:
		return -1
	if charm_ids().has(Charm.RESHUFFLE) and not free_reshuffle_used_this_round:
		return 0
	return PACK_RESHUFFLE_ENERGY

func can_reshuffle_pack(choice: PackChoice) -> bool:
	var cost := pack_reshuffle_cost(choice)
	return cost >= 0 and energy >= cost

## NEU MISCHEN: Karten-Pakete tauschen die Optionen (Zahl und Wahlen bleiben).
func reshuffle_pack_choice(choice: PackChoice, rng: RandomNumberGenerator = null) -> bool:
	if not can_reshuffle_pack(choice) or not pending_pack_choices.has(choice):
		return false
	var cost := pack_reshuffle_cost(choice)
	if cost == 0:
		free_reshuffle_used_this_round = true
	else:
		spend_energy(cost)
	choice.options = _roll_pack_options(choice.pack, rng)
	choice.picks = mini(choice.picks, choice.options.size())
	choice.rerolled = true
	return true

## BESTÄTIGEN eines Pakets: jede gewählte Karte geht ins Lager, Ungewähltes verfällt.
## Liefert {"cards": Array[Pack]} (leer bei ungültiger Wahl).
func confirm_pack_choice(choice: PackChoice, indices: Array) -> Dictionary:
	var result := {"cards": [] as Array[Pack]}
	if choice == null or not pending_pack_choices.has(choice) \
			or not choice.valid_selection(indices):
		return result
	pending_pack_choices.erase(choice)
	var sorted := indices.duplicate()
	sorted.sort()
	for index in sorted:
		var card := grant_pack(choice.options[int(index)] as Pack)
		if card != null:
			(result["cards"] as Array[Pack]).append(card)
	return result

## Der EINE Einlagerungsweg: stempelt die uid und legt das Paket an seinen Platz
## in der Lager-Ordnung - die ist IMMER nach Typ sortiert, eine Lieferung landet also mitten unter ihresgleichen.
## Bewusst ohne Signal: das setzt der Aufrufer, damit eine Sammellieferung nur
## einmal meldet. Ist das Lager voll, wartet das Paket (store_waiting).
func _stash_pack(pack: Pack) -> Pack:
	pack_serial += 1
	pack.pack_uid = pack_serial
	if owned_packs.size() >= STORE_CAPACITY:
		store_waiting.append(pack)  # volles Lager: die Lieferung wartet, nichts geht verloren
		return pack
	owned_packs.append(pack)
	_sort_packs()
	return pack

## Rückt wartende Lieferungen nach, solange Platz ist (älteste zuerst). Der EINE Schreiber der
## Warteschlange; meldet je Nachrücker store_admitted. true = es rückte einer nach.
func _admit_waiting() -> bool:
	var moved := false
	while not store_waiting.is_empty() and owned_packs.size() < STORE_CAPACITY:
		var pack: Pack = store_waiting.pop_front()
		owned_packs.append(pack)
		_sort_packs()
		moved = true
		store_admitted.emit(pack.pack_uid)
	return moved

# --- Das SORTEN-MODELL des Lagers -----------------------------------------------
# Je Sorte (Pack.SHELF_ORDER) EIN Tablett; eine Karte liegt IMMER im Tablett ihrer
# Sorte, ihr PLATZ ist ihr Rang unter den Paketen dieser Sorte in Listenordnung.

## Das TABLETT eines Pakets (-1 = liegt nicht im Lager).
func pack_tray_of(uid: int) -> int:
	var pack := pack_by_uid(uid)
	return Pack.shelf_rank(pack) if pack != null else -1

## Sein PLATZ im Tablett: der Rang unter den Paketen DERSELBEN Sorte.
func pack_cell_of(uid: int) -> int:
	var index := pack_index_of(uid)
	if index < 0:
		return -1
	var tray := Pack.shelf_rank(owned_packs[index])
	var cell := 0
	for i in index:
		if Pack.shelf_rank(owned_packs[i]) == tray:
			cell += 1
	return cell

## Wie viele Pakete im Tablett liegen.
func pack_tray_count(tray: int) -> int:
	var count := 0
	for pack in owned_packs:
		if Pack.shelf_rank(pack) == tray:
			count += 1
	return count

## Wohin die NÄCHSTE Lieferung DIESES Pakets fällt: {Tablett, Platz}; extra staffelt
## eine Salve derselben Sorte.
func next_pack_spot(pack: Pack, extra: int = 0) -> Vector2i:
	var tray := Pack.shelf_rank(pack)
	# Sortiert: sie landet HINTER allen ihres Typs (ihre uid ist die größte).
	var type_key := _type_key(pack)
	var before := 0
	for owned in owned_packs:
		if Pack.shelf_rank(owned) == tray and _type_key(owned) <= type_key:
			before += 1
	return Vector2i(tray, before + maxi(extra, 0))

## Das Paket zu einer uid (null = liegt nicht im Lager).
func pack_by_uid(uid: int) -> Pack:
	var index := pack_index_of(uid)
	return owned_packs[index] if index >= 0 else null

func pack_index_of(uid: int) -> int:
	if uid <= 0:
		return -1
	for i in owned_packs.size():
		if owned_packs[i].pack_uid == uid:
			return i
	return -1

## Räumt das Lager auf: nach Typ (_type_key), dann uid. Ändert nur etwas,
## wenn sich ein Stempel geändert hat.
func tidy_packs() -> void:
	if owned_packs.size() < 2:
		return
	_sort_packs()
	packs_changed.emit()

func _sort_packs() -> void:
	owned_packs.sort_custom(func(a: Pack, b: Pack) -> bool:
		return _tidy_key(a) < _tidy_key(b))

## Sortierschlüssel eines Pakets: Typ, dann uid - der explizite Endvergleich, weil
## sort_custom nicht stabil ist.
func _tidy_key(pack: Pack) -> Array:
	return _type_key(pack) + [pack.pack_uid]

## Der TYP eines Pakets: Sorten-Rang, Inhalts-id und - für Material-Karten, deren
## Inhalt sonst gleich hieße - das häufigste Material ihres Stempels. So liegen Glas-Karten bei Glas-Karten. Seelen-Karten stehen hinter
## den übrigen Sonderkarten, nach Seltenheit, dann id.
func _type_key(pack: Pack) -> Array:
	var shelf_rank := Pack.SHELF_ORDER.find(Pack.shelf_of(pack))
	if shelf_rank < 0:
		shelf_rank = Pack.SHELF_ORDER.size()
	if pack.targets_die():
		return [shelf_rank, 1, pack.essence_rarity(), pack.essence_id, ""]
	var content := pack.type
	if pack.is_catalyst():
		content = pack.catalyst_id
	elif pack.is_operator():
		content = pack.operator_id
	elif pack.fixed_engraving != null:
		content = pack.fixed_engraving.id
	var cells: Array = []
	if pack.stamp != null:
		for entry in pack.stamp.cells:
			cells.append(entry["cell"])
	return [shelf_rank, 0, 0, content, _dominant_id(cells)]

## Die häufigste Material-id dieser Zellen ("" = keine); gleich häufige
## entscheidet die id selbst, damit der Schlüssel fest steht.
static func _dominant_id(net: Array) -> String:
	var counts := {}
	for cell in net:
		if cell is Dictionary and cell.get("kind") == StampNet.KIND_MATERIAL:
			var id := String(cell.get("id", ""))
			counts[id] = int(counts.get(id, 0)) + 1
	var best := ""
	var most := 0
	for id: String in counts:
		var count := int(counts[id])
		if count > most or (count == most and id < best):
			best = id
			most = count
	return best

## Legt ein Paket ohne Zahlung ins Lager und liefert es samt uid.
func grant_pack(pack: Pack) -> Pack:
	var stashed := _stash_pack(pack)
	packs_changed.emit()
	return stashed

## Eine ganze Lieferung auf einmal - EINE Bestandsmeldung, sonst baut das Regal
## bei einer Testlieferung achtzigmal neu. Liefert die Pakete in Lieferreihenfolge.
func grant_packs(packs: Array[Pack]) -> Array[Pack]:
	var landed: Array[Pack] = []
	for pack in packs:
		landed.append(_stash_pack(pack))
	if not landed.is_empty():
		packs_changed.emit()
	return landed

## --- EINE Prägung je Runde ---------------------------------------------------------
## Zurückgesetzt beim Rundenstart; die Erdungsklemme prägt, ohne sie zu verbrauchen -
## auch dann noch, wenn sie schon verbraucht ist.
var presses_this_round := 0

## Prägungen dieser Runde: eine.
func press_limit() -> int:
	return 1

func press_allowed() -> bool:
	return presses_this_round < press_limit()

# --- Die PRÄGUNG mit KARTEN-STEMPELN ---------------------------------------------------
# Ein PLAN ist ein Array von Einträgen {uid, seat, col, row, cell, turns, die, block}: seat BOARD =
# genau aufs Brett (col = Spalte, row = Seite), CLAMP = ein Katalysator, SOUL = eine Seelen-Karte
# auf den Würfel die (Pool-Index) des Bretts block. Die Reihenfolge im Array ist die Folge
# innerhalb einer Sitz-Art; ohne seat sitzt eine Seele auf SOUL, ein Katalysator auf CLAMP, sonst
# Brett. Ein Brett-Eintrag gilt jedem Bank-Block (BENCH_BLOCKS) an derselben Lage. discharge = true entlädt die
# ganze Prägung (Taste ENTLADEN, nur mit dem Entlader).

const PRESS_SEAT_BOARD := "board"
const PRESS_SEAT_CLAMP := "clamp"
const PRESS_SEAT_SOUL := "soul"
## Höchstens so viele Leser je Prägung (Brett, Seele, Erdungsklemme zusammen).
const PRESS_READERS := 4
## Alte Leser zählen noch Scheiben.
const PRESS_SLICES := PRESS_READERS
const PRESS_PRECISE := "precise"
const PRESS_BLIND := "blind"
## So viele Blöcke legt der Tisch je Runde auf die Bank.
const BENCH_BLOCKS := 1
## Der Block auf der Bank: der Spieler wählt ihn (choose_bench_block), er bleibt über Runden stehen.
var bench_block := 0

## Plan-Fehler der Seelen-Karte.
const PRESS_SOUL_NEEDS_DIE := "soul_needs_die"
const PRESS_SOUL_PRECISE_ONLY := "soul_precise_only"

## Blind entlädt alle Ladungen: Ladungen² Stempelungen.
static func blind_count(charges: int) -> int:
	return maxi(0, charges) * maxi(0, charges)

## Prägungen einer entladenen Karte (ohne Nachzündung; die Zahl rechnet der Entlader).
func discharge_shots(pack: Pack) -> int:
	return rig.discharge_shots(pack.charges) if pack != null else 0

## Energie, die das Entladen dieses Plans kostet: 1 je Stempel.
func discharge_cost(plan: Array) -> int:
	return _press_entries(plan).size() * ExpansionRig.DISCHARGE_ENERGY

## Überspannung: dieser Block setzt die laufende Runde aus (-1 = keiner); gesetzt beim Entladen
## als sit_out_next, scharf ab dem nächsten Rundenbeginn, gelöscht mit advance_round.
var sit_out_block := -1
var sit_out_next := -1

## Der Block, der diese Runde aussetzt (-1 = keiner).
func sitting_out_block() -> int:
	return sit_out_block if sit_out_block >= 0 and sit_out_block < block_count() else -1

## Die Würfel des ausgesetzten Blocks (leer = keiner).
func sitting_out_dice() -> Array[DieDefinition]:
	var b := sitting_out_block()
	return block_dice(b) if b >= 0 else [] as Array[DieDefinition]

## Die Zulage jeder Karten-Stempelung: der Lötkolben.
func card_stamp_terms() -> Dictionary:
	return {"pointer_add": charm_ids().has(Charm.SOLDERING_IRON)}

## Der Block auf der Bank (bench_block, auf die Blockzahl geklemmt). Die Bank zeigt eine Reihe,
## ein Blocktausch ändert sie also nicht.
func bench_blocks() -> Array[int]:
	var out: Array[int] = []
	var count := block_count()
	if count <= 0:
		return out
	var first := clampi(bench_block, 0, count - 1)
	for k in mini(BENCH_BLOCKS, count):
		out.append((first + k) % count)
	return out

## Legt Block k auf die Bank; gesperrt, sobald diese Runde geprägt wurde. Der Aufrufer verwirft
## den ungebuchten Plan, er gehört zum alten Block.
func choose_bench_block(k: int) -> bool:
	if presses_this_round > 0 or k < 0 or k >= block_count():
		return false
	if k != bench_block:
		bench_block = k
		press_changed.emit()
	return true

## Der Plan, normalisiert und geordnet: [{slice, uid, pack, seat, die, block, col, row, cell, turns}].
## Ein Eintrag ohne Karte bleibt mit pack = null stehen, damit die Prüfung ihn nennt.
func _press_entries(plan: Array) -> Array[Dictionary]:
	var bench := bench_blocks()
	var out: Array[Dictionary] = []
	for i in plan.size():
		var raw: Variant = plan[i]
		if not (raw is Dictionary) or (raw as Dictionary).is_empty():
			continue
		var entry: Dictionary = raw
		var uid := int(entry.get("uid", 0))
		var pack := pack_by_uid(uid)
		var seat := String(entry.get("seat", _default_seat(pack)))
		var die := int(entry.get("die", -1))
		var board := int(entry.get("block", -1))
		if board < 0 and die >= 0:
			board = bench.find(block_of(die))
		out.append({"slice": int(entry.get("slice", i)), "index": i, "uid": uid, "pack": pack, "seat": seat,
			"die": die, "block": board,
			"col": int(entry.get("col", -1)), "row": int(entry.get("row", -1)),
			"cell": int(entry.get("cell", 0)), "turns": int(entry.get("turns", 0))})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["slice"]) != int(b["slice"]):
			return int(a["slice"]) < int(b["slice"])
		return int(a["index"]) < int(b["index"]))
	return out

## Der Sitz eines Eintrags ohne seat.
static func _default_seat(pack: Pack) -> String:
	if pack != null and pack.targets_die():
		return PRESS_SEAT_SOUL
	if pack != null and pack.is_catalyst():
		return PRESS_SEAT_CLAMP
	return PRESS_SEAT_BOARD

## Die Einträge eines Sitzes, in Reihenfolge.
static func _seated(entries: Array[Dictionary], seat: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry in entries:
		if String(entry["seat"]) == seat:
			out.append(entry)
	return out

## Pool-Indizes des Blocks row.
func _block_indices(row: int) -> Array[int]:
	var out: Array[int] = []
	for i in range(row * BLOCK_SIZE, mini((row + 1) * BLOCK_SIZE, owned_pool.size())):
		if i >= 0:
			out.append(i)
	return out

## Je Bank-Brett die Pool-Indizes seines Blocks.
func _bench_indices() -> Array:
	var out: Array = []
	for row in bench_blocks():
		out.append(_block_indices(row))
	return out

## Die Breite, die auf JEDEM Bank-Brett Würfel trägt.
static func _bench_width(bench: Array) -> int:
	var width := BLOCK_SIZE
	for block: Array in bench:
		width = mini(width, block.size())
	return width if not bench.is_empty() else 0

## Der Fehler EINES Eintrags ("" = er taugt), ohne Runden- und Überlappungs-Prüfung.
func _press_entry_error(entry: Dictionary, bench: Array, discharge := false) -> String:
	var pack: Pack = entry["pack"]
	if pack == null:
		return "unknown_card"
	if pack.charges < 1:
		return "no_charges"
	if discharge:
		return PRESS_SOUL_PRECISE_ONLY if pack.targets_die() else discharge_refusal(pack)
	var seat := String(entry["seat"])
	if pack.targets_die():
		if seat != PRESS_SEAT_SOUL:
			return "seat"
		var board := int(entry["block"])
		if board < 0 or board >= bench.size() or not (bench[board] as Array).has(int(entry["die"])):
			return PRESS_SOUL_NEEDS_DIE
		return ""
	if pack.is_catalyst():
		return "" if seat == PRESS_SEAT_CLAMP else "seat"
	if seat != PRESS_SEAT_BOARD:
		return "seat"
	if pack.stamp == null:
		return "no_stamp"
	if int(entry["col"]) < 0 or int(entry["row"]) < 0:
		return "die"
	if _board_fields(pack.stamp, entry, _bench_width(bench)).is_empty():
		return "placement"
	return ""

## Warum dieser Stempel nicht entladen darf ("" = er darf).
static func discharge_refusal(pack: Pack) -> String:
	if pack == null:
		return "empty"
	if pack.targets_die():
		return "soul"
	if pack.is_catalyst() or pack.stamp == null or not pack.blind_allowed():
		return "blind_forbidden"
	return ""

## Die Brettfelder eines Eintrags; leer = ungültig oder über width Spalten hinaus.
static func _board_fields(stamp: BossStamp, entry: Dictionary, width: int) -> Array[Vector2i]:
	var fields := stamp.board_cells(int(entry["col"]), int(entry["row"]),
		int(entry["cell"]), int(entry["turns"]))
	for field in fields:
		if field.x >= width:
			fields.clear()
			break
	return fields

## Ist dieser Plan jetzt prägbar? "" = ja, sonst ein Grund-Schlüssel.
func press_plan_error(plan: Array, discharge := false) -> String:
	var bench := _bench_indices()
	if bench.is_empty():
		return "row"
	if discharge and not rig.discharge_allowed():
		return "no_discharge"
	var entries := _press_entries(plan)
	if entries.is_empty():
		return "empty"
	if entries.size() > PRESS_READERS:
		return "readers"
	var uids: Array[int] = []
	var souls: Array[int] = []
	var grounded := false
	var stamps := false
	for entry in entries:
		if uids.has(int(entry["uid"])):
			return "duplicate"
		uids.append(int(entry["uid"]))
		var err := _press_entry_error(entry, bench, discharge)
		if err != "":
			return err
		var pack: Pack = entry["pack"]
		if pack.catalyst_id == Pack.CATALYST_GROUND:
			grounded = true
		elif not pack.is_catalyst():
			stamps = true
		if String(entry["seat"]) == PRESS_SEAT_SOUL:
			if souls.has(int(entry["die"])):
				return "soul_twice"
			souls.append(int(entry["die"]))
	if not stamps:
		return "empty"
	if not press_allowed() and not grounded:
		return "spent"
	if discharge and energy < entries.size() * ExpansionRig.DISCHARGE_ENERGY:
		return "energy"
	return ""

## Brettfeld -> uid für jeden gültigen Brett-Eintrag des Plans;
## Stempel stapeln, der zuletzt gelegte (oberste) gewinnt.
func press_board_fields(plan: Array) -> Dictionary:
	var bench := _bench_indices()
	var out := {}
	for entry in _seated(_press_entries(plan), PRESS_SEAT_BOARD):
		if _press_entry_error(entry, bench) != "":
			continue
		for field in _board_fields((entry["pack"] as Pack).stamp, entry, _bench_width(bench)):
			out[field] = int(entry["uid"])
	return out

## Paßt die Karte uid in dieser Lage auf die Bretter? Andere Stempel darunter stören nicht (sie stapeln).
func press_fits(_plan: Array, uid: int, col: int, row_at: int, cell: int, turns: int) -> bool:
	var pack := pack_by_uid(uid)
	if pack == null or pack.stamp == null:
		return false
	var fields := _board_fields(pack.stamp,
		{"col": col, "row": row_at, "cell": cell, "turns": turns}, _bench_width(_bench_indices()))
	return not fields.is_empty()

## VORSCHAU: je Bank-Brett Kopien seiner Würfel nach allen Brett-Einträgen in Reihenfolge, dann
## seinen Seelen; ungültige Einträge fallen aus. {boards: [dice je Brett], rows, steps}; steps wie
## bei press_cards.
func press_preview(plan: Array) -> Dictionary:
	var bench := _bench_indices()
	var boards: Array = []
	for block: Array[int] in bench:
		var dice: Array[DieDefinition] = []
		for i in block:
			dice.append(owned_pool[i].instantiate())
		boards.append(dice)
	var steps: Array[Dictionary] = []
	var terms := card_stamp_terms()
	var entries := _press_entries(plan)
	for board in bench.size():
		var block: Array[int] = bench[board]
		var shot := 0
		for entry in _seated(entries, PRESS_SEAT_BOARD):
			if _press_entry_error(entry, bench) == "":
				steps.append(_stamp_step(boards[board], block, board, shot,
					(entry["pack"] as Pack).stamp, entry, PRESS_PRECISE, terms))
				shot += 1
		for entry in _seated(entries, PRESS_SEAT_SOUL):
			if int(entry["block"]) == board and _press_entry_error(entry, bench) == "":
				var at := block.find(int(entry["die"]))
				steps.append(_soul_step((boards[board] as Array)[at], entry["pack"], entry, board, shot, false))
				shot += 1
	return {"boards": boards, "rows": bench_blocks(), "steps": steps}

## Eine Stempelung aufs Brett board samt Bericht für die Zeremonie; dice = die Würfel des Blocks
## in Spalten-Reihenfolge, block = ihre Pool-Indizes. shot zählt die Lage: gleiche Lagen beider
## Bretter schlagen zugleich ein. Jeder Treffer nennt Spalte (slot), Seite und Pool-Index (die).
func _stamp_step(dice: Array, block: Array[int], board: int, shot: int, stamp: BossStamp,
		lay: Dictionary, mode: String, terms: Dictionary, glow := false) -> Dictionary:
	var col := int(lay["col"])
	var row := int(lay["row"])
	var cell := int(lay["cell"])
	var turns := int(lay["turns"])
	var result := CardStamping.apply_board(dice, stamp, col, row, cell, turns, terms)
	var hits: Array[Dictionary] = []
	var afterglow: Array[Dictionary] = []
	for hit: Dictionary in result["hits"]:
		hits.append({"slot": hit["slot"], "face": hit["face"], "die": block[int(hit["slot"])]})
		if glow and result["valid"]:
			afterglow.append_array(_count_discharge_hit(dice[int(hit["slot"])], int(hit["slot"]), int(hit["face"])))
	return {"slice": int(lay["slice"]), "uid": int(lay["uid"]), "mode": mode, "board": board,
		"shot": shot, "col": col, "row": row, "cell": cell, "turns": turns, "hits": hits,
		"targets": result["targets"], "touched": result["touched"],
		"fizzled": result["fizzled"], "afterglow": afterglow}

## Zählt einen entladenen Treffer der Seite; Nachglühen hebt sie um v je früherem Treffer, NACH dem
## Stempel. [{slot, face, add}] für die Zeremonie.
func _count_discharge_hit(die: DieDefinition, slot: int, face: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if die == null or face < 0 or face >= die.discharge_hits.size():
		return out
	var add := rig.afterglow_bonus(die.discharge_hits[face])
	if add > 0:
		die.faces[face] += add
		out.append({"slot": slot, "face": face, "add": add})
	die.discharge_hits[face] += 1
	return out

## Eine Seelen-Prägung samt Bericht: die neue Seele, die alte ist verloren. book = auf
## dem echten Würfel (dann leert sich sein Laufzustand).
func _soul_step(die: DieDefinition, pack: Pack, entry: Dictionary, board: int, shot: int,
		book: bool) -> Dictionary:
	var replaced := CardStamping.apply_essence(die, pack.essence_id)
	if book:
		clear_essence_state(die)
	return {"slice": int(entry["slice"]), "uid": int(entry["uid"]), "mode": PRESS_PRECISE,
		"board": board, "shot": shot,
		"die": int(entry["die"]), "essence": pack.essence_id, "replaced": replaced,
		"col": -1, "row": -1, "cell": 0, "turns": 0, "hits": [] as Array[Dictionary],
		"targets": [] as Array[Dictionary], "touched": [] as Array[Dictionary],
		"fizzled": [] as Array[Dictionary]}

## Leert den Laufzustand einer Seele an diesem Würfel (Phosphor-Speicher).
func clear_essence_state(die: DieDefinition) -> void:
	if die == null:
		return
	essence_phosphor_store.erase(die.get_instance_id())
	essence_phosphor_mult.erase(die.get_instance_id())

## Eine zufällige Stempelung: eine gültige Lage auf width Spalten, gleichverteilt.
func _blind_shot(stamp: BossStamp, width: int, entry: Dictionary,
		rng: RandomNumberGenerator) -> Dictionary:
	var lages: Array[Dictionary] = []
	for lage in stamp.board_placements():
		var fits := true
		for field: Vector2i in lage["cells"]:
			fits = fits and field.x < width
		if fits:
			lages.append(lage)
	var lage: Dictionary = lages[_rand_index(rng, lages.size())] if not lages.is_empty() \
		else {"col": 0, "row": 0, "cell": 0, "turns": 0}
	return {"slice": entry["slice"], "uid": entry["uid"], "col": lage["col"],
		"row": lage["row"], "cell": lage["cell"], "turns": lage["turns"]}

## Eine entladene Prägung: zufällige Lage plus die Blöcke neben der Bank, die sie mittrifft (extra).
func _discharge_lay(pack: Pack, entry: Dictionary, width: int, all_blocks: Array, bench_rows: Array,
		rng: RandomNumberGenerator) -> Dictionary:
	var lay := _blind_shot(pack.stamp, width, entry, rng)
	lay["stamp"] = pack.stamp
	lay["extra"] = rig.discharge_extra_blocks(all_blocks, bench_rows, rng)
	return lay

static func _rand_index(rng: RandomNumberGenerator, count: int) -> int:
	if count <= 1:
		return 0
	return rng.randi_range(0, count - 1) if rng != null else randi_range(0, count - 1)

## DIE PRÄGUNG: bucht den ganzen Plan atomar - erst das Brett in Planfolge (jede Stempelung auf
## den Stand der vorigen), dann die Seelen. Jeder Stempel kostet 1 Ladung; Seelen brennen IMMER
## aus. discharge: jeder Stempel gibt alle Ladungen als discharge_shots zufällige Lagen (Brett −1 =
## ein Block neben der Bank), kostet Energie und zählt die Treffer je Seite. Die
## Erdungsklemme läßt die Prägung stehen. Ungültig = {} und nichts gebucht.
## {steps, free, burned, kept (Zwinge), residual, energy, money, sit_out}.
func press_cards(plan: Array, rng: RandomNumberGenerator = null, discharge := false) -> Dictionary:
	if press_plan_error(plan, discharge) != "":
		return {}
	var bench := _bench_indices()
	var terms := card_stamp_terms()

	var steps: Array[Dictionary] = []
	var used := {}
	var grounded := false
	var entries := _press_entries(plan)
	var lays: Array[Dictionary] = []
	var bench_rows := bench_blocks()
	if discharge:
		var all_blocks: Array = range(block_count())
		for entry in entries:
			var pack: Pack = entry["pack"]
			for k in discharge_shots(pack):
				lays.append(_discharge_lay(pack, entry, _bench_width(bench), all_blocks, bench_rows, rng))
				# Nachzündung: eine neue Lage, die selbst nicht weiter zündet.
				if rig.reignites(rng):
					var again := _discharge_lay(pack, entry, _bench_width(bench), all_blocks, bench_rows, rng)
					again["reignited"] = true
					lays.append(again)
			used[pack] = pack.charges
	else:
		for entry in _seated(entries, PRESS_SEAT_BOARD):
			var pack: Pack = entry["pack"]
			var lay := entry.duplicate()
			lay["stamp"] = pack.stamp
			lays.append(lay)
			used[pack] = 1
		for entry in _seated(entries, PRESS_SEAT_SOUL):
			used[entry["pack"]] = 1
		for entry in _seated(entries, PRESS_SEAT_CLAMP):
			var pack: Pack = entry["pack"]
			grounded = grounded or pack.catalyst_id == Pack.CATALYST_GROUND
			used[pack] = 1
	var mode := PRESS_BLIND if discharge else PRESS_PRECISE
	for board in bench.size():
		var block: Array[int] = bench[board]
		var block_dice: Array = []
		for i in block:
			block_dice.append(owned_pool[i])
		var shot := 0
		for lay in lays:
			var step := _stamp_step(block_dice, block, board, shot, lay["stamp"], lay, mode, terms, discharge)
			step["block"] = bench_rows[board]
			steps.append(step)
			shot += 1
		if discharge:
			continue
		for entry in _seated(entries, PRESS_SEAT_SOUL):
			if int(entry["block"]) == board:
				steps.append(_soul_step(owned_pool[int(entry["die"])], entry["pack"], entry, board,
					shot, true))
				shot += 1
	# Treffer neben der Bank (Überschlag, Flächenbrand): Brett −1, dieselbe Lage und derselbe Schlag.
	for shot in lays.size():
		var lay: Dictionary = lays[shot]
		for row: int in lay.get("extra", []):
			var block := _block_indices(row)
			var block_dice: Array = []
			for i in block:
				block_dice.append(owned_pool[i])
			var step := _stamp_step(block_dice, block, -1, shot, lay["stamp"], lay, mode, terms, true)
			step["block"] = row
			steps.append(step)
	var burned: Array[int] = []
	var kept: Array[int] = []
	var residual: Array[int] = []
	var survive := CharmEffects.pack_survive_chance(charm_ids())
	for pack: Pack in used:
		pack.charges -= int(used[pack])
		if pack.charges > 0:
			continue
		if pack.targets_die():
			burned.append(pack.pack_uid)  # die Zwinge rettet keine Seele
			continue
		if discharge and rig.residual_keeps(rng):
			pack.charges = 1
			residual.append(pack.pack_uid)
			continue
		var roll := rng.randf() if rng != null else randf()
		if survive > 0.0 and roll < survive:
			pack.charges = 1  # Zwinge: die letzte Ladung bleibt
			kept.append(pack.pack_uid)
		else:
			burned.append(pack.pack_uid)
	for uid in burned:
		owned_packs.remove_at(pack_index_of(uid))
	var paid := 0
	var recovered := 0
	if discharge:
		paid = used.size() * ExpansionRig.DISCHARGE_ENERGY
		spend_energy(paid)
		recovered = rig.recovery_money() * used.size()
		if recovered > 0:
			add_money(recovered)
		if rig.overvoltage() and not bench_rows.is_empty():
			sit_out_next = bench_rows[0]
	_admit_waiting()
	if not grounded:
		presses_this_round += 1
	packs_changed.emit()
	press_changed.emit()
	note_pool_changed()
	return {"steps": steps, "free": grounded, "burned": burned, "kept": kept, "residual": residual,
		"energy": paid, "money": recovered, "sit_out": sit_out_next if discharge and rig.overvoltage() else -1}

# --- Steckplätze: Module auf den Kombinations-Chips -------------------------

## Grundzahl der Steckplätze je Chip - alle ab Runde 1 offen.
const SOCKETS_PER_COMBO := 3

## Steckplätze eines Chips: fest drei.
func socket_count(_combo_key: String) -> int:
	return SOCKETS_PER_COMBO

## Belegung eines Chips, auf socket_count aufgefüllt (null = frei). NUR lesen -
## geschrieben wird über install_pending_part/move_part.
func parts_of(combo_key: String) -> Array:
	if not DiceScoring.HAND_PRIORITY.has(combo_key):
		return []
	var fitted := _fit_sockets(combo_parts.get(combo_key, []))
	combo_parts[combo_key] = fitted
	return fitted

## Freie Steckplätze über alle Chips.
func free_socket_count() -> int:
	var free := 0
	for key: String in DiceScoring.HAND_PRIORITY:
		free += socket_count(key) - ComboPartEffects.part_count(combo_parts.get(key, []))
	return free

## Hat ein weiteres Modul noch Platz? Die wartenden zählen schon mit.
func parts_room() -> bool:
	return free_socket_count() - pending_parts.size() >= 1

## Die Belegung, mit der gewertet wird.
func scoring_parts() -> Dictionary:
	return combo_parts

## Ein echter Fumble scharft jeden gesteckten Nachbrenner (counter 1 = scharf).
func _arm_afterburners() -> void:
	for key in combo_parts:
		for part in combo_parts[key]:
			if part != null and part.id == ComboPart.AFTERBURNER and part.counter == 0:
				part.counter = 1
				combo_parts_changed.emit(String(key))

## Was den Fumble-Zähler gerade liest, je Zeile "Name: Wirkung" - für den Hub-Hinweis.
func fumble_readers() -> Array[String]:
	var lines: Array[String] = []
	var ids := charm_ids()
	var mult := CharmEffects.unlucky_bird_mult(farkle_count) * ids.count(Charm.UNLUCKY_BIRD)
	if mult > 0:
		lines.append("Pechvogel: +%d Mult" % mult)
	if ids.has(Charm.BROKEN_MIRROR) and farkle_count > 0:
		lines.append("Zerbrochener Spiegel: +%d Mult" % (farkle_count * ids.count(Charm.BROKEN_MIRROR)))
	var pension := CharmEffects.fumble_pension(farkle_count) * ids.count(Charm.FUMBLE_PENSION)
	if pension > 0:
		lines.append("Fumble-Rente: +$%d am Rundenende" % pension)
	var cat := CharmEffects.black_cat_discount(farkle_count, ids)
	if cat > 0.0:
		lines.append("Schwarze Katze: Ladenpreise −%d%%" % roundi(cat * 100.0))
	if ids.has(Charm.GALLOWS_REPRIEVE) and round_fumbles > 0:
		lines.append("Galgenfrist: Blind dieser Runde −%d%%" % roundi((1.0 - _round_goal_factor_reprieve()) * 100.0))
	return lines

func _round_goal_factor_reprieve() -> float:
	var reprieve := charm_ids().count(Charm.GALLOWS_REPRIEVE)
	return pow(1.0 - CharmEffects.GALLOWS_REPRIEVE_CUT, round_fumbles * reprieve)

## Ladenpreis eines Modul-Pakets in $ (Supraleiter, Schnäppchenjäger, dann der Ladenfaktor).
func module_pack_shop_price(module_pack: ModulePack) -> int:
	var ids := charm_ids()
	return shop_price(CharmEffects.pack_price(CharmEffects.part_price(module_pack.price, ids), "", ids))

## Die Stufen-Gewichte der Modul-Pakete im Laden.
func shop_module_pack_grade_weights() -> Array:
	return ModulePack.shop_grade_weights(shop_tier())

## Bucht ein Modul in pending_parts - als EIGENE Instanz (Zählwerk-Zustand).
## from_pack = aus einem Modul-Paket: sein Einbau darf ein steckendes VERDRÄNGEN.
## from_pot = aus dem Topf: liegt in der Grube, verdrängt nie, wird nie verworfen.
func stash_part(part: ComboPart, from_pack := false, from_pot := false) -> ComboPart:
	var own := part.instantiate()
	own.from_pack = from_pack
	own.from_pot = from_pot and not from_pack
	pending_parts.append(own)
	pending_parts_changed.emit()
	return own

## Was der Einbau des nächsten Teils auf diesem Platz verdrängt (null = nichts) -
## und ob es dabei VERLOREN geht (Modul aus einem Paket).
func install_displaces(combo_key: String, slot: int, pending_index := 0) -> ComboPart:
	if pending_index < 0 or pending_index >= pending_parts.size() \
			or not _valid_socket(combo_key, slot):
		return null
	return parts_of(combo_key)[slot]

func install_loses_displaced(pending_index := 0) -> bool:
	return pending_index >= 0 and pending_index < pending_parts.size() \
		and pending_parts[pending_index].from_pack

## Baut das nächste wartende Teil ein (Wett- und Rampenlicht-Module gehen der Reihe nach).
func install_pending_part(combo_key: String, slot: int) -> bool:
	return install_pending_part_at(0, combo_key, slot)

## Baut das wartende Teil pending_index in combo_key/slot ein. Ein belegter Platz
## tauscht: das alte Teil wird zum nächsten offenen Einbau - kommt das neue aus
## einem Modul-Paket, ist das alte VERLOREN (sonst kreiste es ewig).
func install_pending_part_at(pending_index: int, combo_key: String, slot: int) -> bool:
	if pending_index < 0 or pending_index >= pending_parts.size() \
			or not _valid_socket(combo_key, slot):
		return false
	var part := pending_parts[pending_index]
	var sockets := parts_of(combo_key).duplicate()
	var displaced: ComboPart = sockets[slot]
	sockets[slot] = part
	combo_parts[combo_key] = _fit_sockets(sockets)
	var from_pack := part.from_pack
	part.from_pack = false
	part.from_pot = false
	pending_parts.remove_at(pending_index)
	if displaced != null and not from_pack:
		pending_parts.insert(0, displaced)
	last_lapsed_parts.clear()
	# Nur ein Wurf zählt herunter (direkt gestashte Paket-Module kennen keinen).
	if from_pack and module_keeps > 0:
		module_keeps -= 1
		if module_keeps == 0:
			_lapse_pack_parts()
	_settle_module_keeps()
	_release_guarded(combo_key)
	pending_parts_changed.emit()
	combo_parts_changed.emit(combo_key)
	return true

## VERWERFEN: ein neues Paket-Modul zurück in den Beutel - es ist dann weg.
## Nur from_pack-Module; ein verdrängtes oder gewonnenes bleibt.
func discard_pending_part(index: int) -> bool:
	if index < 0 or index >= pending_parts.size() or not pending_parts[index].from_pack:
		return false
	pending_parts.remove_at(index)
	_settle_module_keeps()
	pending_parts_changed.emit()
	return true

## Der Wurf ist aufgebraucht: jedes übrige Paket-Modul verfällt mit dem Beutel.
func _lapse_pack_parts() -> void:
	for i in range(pending_parts.size() - 1, -1, -1):
		if pending_parts[i].from_pack:
			last_lapsed_parts.insert(0, pending_parts[i])
			pending_parts.remove_at(i)

## Ohne wartendes Paket-Modul gibt es auch nichts mehr einzubauen.
func _settle_module_keeps() -> void:
	for part in pending_parts:
		if part.from_pack:
			return
	module_keeps = 0

## Der erste freie Steckplatz eines Chips (-1 = keiner).
func first_free_socket(combo_key: String) -> int:
	return parts_of(combo_key).find(null)

## Wohin ein Tipp beim EINBAU steckt (-1 = nirgends): ein freier Platz immer, ein
## belegter nur im Bearbeitungs-Fenster (sonst wäre der Tausch ein Umstecken
## mitten in der Runde); slot -1 = der Chip selbst, also sein erster freier.
func install_target(combo_key: String, slot: int, editable: bool) -> int:
	if not DiceScoring.HAND_PRIORITY.has(combo_key):
		return -1
	if slot < 0:
		return first_free_socket(combo_key)
	if not _valid_socket(combo_key, slot):
		return -1
	if parts_of(combo_key)[slot] == null or editable:
		return slot
	return -1

## Kann ein wartendes Teil jetzt überhaupt stecken? Ohne freien Platz nur per
## Tausch, und der braucht das Bearbeitungs-Fenster.
func can_install_pending(editable: bool) -> bool:
	if pending_parts.is_empty():
		return false
	return free_socket_count() > 0 or editable

## Steckt ein Teil um; ein belegtes Ziel tauscht. editable = das Bearbeitungs-
## Fenster des Aufrufers (Laden, vor dem ersten Wurf) - zu, dann bleibt alles.
func move_part(from_key: String, from_slot: int, to_key: String, to_slot: int, editable: bool = true) -> bool:
	if not editable or not _valid_socket(from_key, from_slot) or not _valid_socket(to_key, to_slot):
		return false
	if from_key == to_key and from_slot == to_slot:
		return false
	var part: ComboPart = parts_of(from_key)[from_slot]
	if part == null:
		return false
	if from_key == to_key:
		var sockets := parts_of(from_key).duplicate()
		sockets[from_slot] = sockets[to_slot]
		sockets[to_slot] = part
		combo_parts[from_key] = sockets
	else:
		var from_sockets := parts_of(from_key).duplicate()
		var to_sockets := parts_of(to_key).duplicate()
		from_sockets[from_slot] = to_sockets[to_slot]
		to_sockets[to_slot] = part
		combo_parts[from_key] = from_sockets
		combo_parts[to_key] = to_sockets
		_release_guarded(to_key)
		combo_parts_changed.emit(to_key)
	_release_guarded(from_key)
	combo_parts_changed.emit(from_key)
	return true

## Was eine Wertung dieser Kombination mitzündet (sie selbst zuerst, dann die Brücken).
func chain_keys(combo_key: String) -> Array[String]:
	return ComboPartEffects.chain_keys(scoring_parts(), combo_key, throttled_combos)

## Alle Steckplätze dieser Kette - das, womit die Würfel der Hand zünden.
func chain_chip(combo_key: String) -> Array:
	return ComboPartEffects.merged_chip(scoring_parts(), chain_keys(combo_key), energy)

## Die Kette wurde gewertet: Zählwerke und Schwingkreise wachsen, Münzprüfer zahlen.
## Gebucht beim Nehmen, VOR der Zeremonie. Liefert das gezahlte Geld.
func book_combo_scored(combo_key: String) -> int:
	var money_gain := 0
	var parts := scoring_parts()
	for key in chain_keys(combo_key):
		var sockets: Array = parts.get(key, [])
		var grew := false
		for part in sockets:
			if part != null and (part.id == ComboPart.COUNTER or part.id == ComboPart.RESONATOR):
				part.counter += ComboPartEffects.weight(sockets, part)  # die Kopplung zählt mit
				grew = true
			elif part != null and part.id == ComboPart.AFTERBURNER and part.counter > 0:
				part.counter = 0  # der Nachbrenner hat gezündet
				grew = true
		money_gain += ComboPartEffects.scoring_money(sockets)
		if grew:
			combo_parts_changed.emit(key)
	if money_gain > 0:
		add_money(money_gain)
	return money_gain

## Stromabnehmer: Energie je Wertung; was über den Deckel läuft, verfällt.
## Liefert, was wirklich im Speicher ankam - so viele Lichter fliegen.
func book_part_energy(combo_key: String) -> int:
	return book_copper_energy(ComboPartEffects.scoring_energy(chain_chip(combo_key)))

## Sperrdiode: dieser Chip wird nie gedrosselt und verliert beim Hitzestau kein Modul.
func _chip_guarded(combo_key: String) -> bool:
	return ComboPartEffects.has_part(combo_parts.get(combo_key, []), ComboPart.BLOCKING_DIODE)

## Eine frisch gesteckte Sperrdiode hebt auf, was den Chip schon getroffen hat.
func _release_guarded(combo_key: String) -> void:
	if not _chip_guarded(combo_key):
		return
	throttled_combos.erase(combo_key)

func _valid_socket(combo_key: String, slot: int) -> bool:
	return DiceScoring.HAND_PRIORITY.has(combo_key) and slot >= 0 and slot < socket_count(combo_key)

## Bringt eine Belegung auf die drei Plätze: auffüllen mit null, was darüber liegt, rückt
## in freie Plätze davor (alte Belegungen mit mehr Plätzen).
func _fit_sockets(sockets: Array) -> Array:
	var out := sockets.duplicate()
	while out.size() < SOCKETS_PER_COMBO:
		out.append(null)
	while out.size() > SOCKETS_PER_COMBO:
		var tail = out.pop_back()
		var free := out.find(null)
		if tail != null and free >= 0:
			out[free] = tail
	return out

## Rundenbeginn: Runden-Marken zurücksetzen, Lumpensammler würfelt seine Glückszahl neu,
## Rampenlicht wählt seine Kombination, der Topf zieht die Ware der ersten Überladung.
## Läuft NACH der Boss-Entscheidung, denn die Kondition steht dann.
func apply_round_start_charms() -> void:
	roll_essence_round_state()
	var ids := charm_ids()
	if ids.has(Charm.RAG_COLLECTOR):
		_roll_lumpensammler_value()
	throttled_combos = [] as Array[String]
	spotlight_claimed_this_round = false
	packs_opened_this_round = 0
	free_reshuffle_used_this_round = false
	chimney_used_this_round = false
	sit_out_block = sit_out_next
	sit_out_next = -1
	bars_paid = 0
	_round_income_paid = false
	_begin_rig_round()
	pot_changed.emit()
	if presses_this_round > 0:
		presses_this_round = 0
		press_changed.emit()
	if CharmEffects.has_spotlight(ids):
		spotlight_combo = DiceScoring.HAND_PRIORITY.pick_random()
	else:
		spotlight_combo = ""

func is_boss_round() -> bool:
	return in_boss_round

## Meldet eine genommene Hand an die Boss-Konditionen: Allrounder sperrt genau
## diese Kombination, das Standardprotokoll alle anderen. Liefert true, wenn die
## Drossel dadurch gewachsen ist (die Chips müssen dann neu gezeichnet werden).
func note_hand_taken(combo_key: String) -> bool:
	var before := throttled_combos.size()
	if _clause_active(DealClause.ALL_ROUNDER) and not throttled_combos.has(combo_key) and not _chip_guarded(combo_key):
		throttled_combos.append(combo_key)
	if _clause_active(DealClause.STANDARD_PROTOCOL):
		for key: String in DiceScoring.HAND_PRIORITY:
			if key != combo_key and not throttled_combos.has(key) and not _chip_guarded(key):
				throttled_combos.append(key)
	return throttled_combos.size() > before

## Strafgebühr (Boss): Platz des Charms, den dieser Fumble zerstört (-1 = keiner).
## Gewählt wird hier, entfernt erst mit destroy_charm - die Diskette muss vorher heraus.
func fumble_charm_loss(rng: RandomNumberGenerator = null) -> int:
	if not _clause_active(DealClause.PENALTY_FEE):
		return -1
	var slots: Array[int] = []
	for i in owned_charms.size():
		slots.append(i)
	if slots.is_empty():
		return -1
	return slots[rng.randi_range(0, slots.size() - 1) if rng != null \
		else randi_range(0, slots.size() - 1)]

## Entfernt den Charm auf Platz index ersatzlos.
func destroy_charm(index: int) -> void:
	if index < 0 or index >= owned_charms.size():
		return
	owned_charms.remove_at(index)
	charms_changed.emit()

## Paritäts-Filter der Boss-Konditionen (DiceScoring.PARITY_*).
func parity_filter() -> int:
	if _clause_active(DealClause.TILTED_FLOOR):
		return DiceScoring.PARITY_ODD
	if _clause_active(DealClause.BALANCED_SCALES):
		return DiceScoring.PARITY_EVEN
	return DiceScoring.PARITY_ANY

## All in: so viele Hände dürfen diese Runde genommen werden.
func max_hands_this_round() -> int:
	return 1 if _clause_active(DealClause.ALL_IN) else POOL_SIZE

# --- Blind-Kurve und Ampel --------------------------------------------------------
## Ampel des Rundenschnitts gegen einen Blind: über dem 1,5-fachen „gut“, ab dem Blind
## „knapp“, darunter „rot“ ("" = noch kein Schnitt).
const MARGIN_GOOD_FACTOR := 1.5
const MARGIN_GOOD := "gut"
const MARGIN_TIGHT := "knapp"
const MARGIN_SHORT := "rot"

## Wachstum des Blinds beim Eintritt in die normale Runde leg der Etappe (1-basiert).
static func blind_growth(leg: int) -> float:
	return BLIND_GROWTH_BASE + BLIND_GROWTH_STEP * float(maxi(leg, 1) - 1)

## Endlos-Etappe bei so vielen geschlagenen Bossen (0 = keine).
func endless_stage(beaten: int = bosses_beaten) -> int:
	return maxi(0, beaten - BOSS_COUNT + 1) if endless else 0

## Wachstum mit dem Endlos-Aufschlag der Etappe.
func round_growth(leg: int, beaten: int = bosses_beaten) -> float:
	return blind_growth(leg) + ENDLESS_GROWTH_STEP * float(endless_stage(beaten))

## Projektion des Blinds der Runde k ohne Aufschub, gerundet (die Boss-Runde nennt den Blind).
func projected_blind(k: int) -> int:
	var value := blind_value
	var leg := leg_round
	var boss := in_boss_round
	var beaten := bosses_beaten
	for n in range(round_number + 1, k + 1):
		if boss:
			boss = false
			beaten += 0 if boss_paid and n == round_number + 1 else 1
			leg = 1
			value *= 1.0 + round_growth(leg, beaten)
		elif leg >= LEG_ROUNDS:
			boss = true
		else:
			leg += 1
			value *= 1.0 + round_growth(leg, beaten)
	return floor_to_blind(value)

## Blind der Runde n: gespielt (Historie), laufend (wirksam) oder projiziert.
func roadmap_goal(n: int) -> int:
	if n < round_number:
		if n >= 1 and n - 1 < blind_history.size():
			return blind_history[n - 1]
		return floor_to_blind(float(BASE_GOAL))
	if n == round_number:
		return effective_goal()
	return projected_blind(n)

## Ampel des Rundenschnitts gegen einen Blind.
static func margin_of(typical: float, blind: int) -> String:
	if typical <= 0.0 or blind <= 0:
		return ""
	if typical > float(blind) * MARGIN_GOOD_FACTOR:
		return MARGIN_GOOD
	return MARGIN_TIGHT if typical >= float(blind) else MARGIN_SHORT

# --- Laufwerte: bin ich dem Haus noch voraus? ----------------------------------

## Rundenschnitt: geometrisches Mittel der letzten SCORE_WINDOW beendeten Runden
## (0 = noch keine beendete Runde). Nullrunden zählen als 1.
func typical_score() -> float:
	if round_scores.is_empty():
		return 0.0
	var recent := round_scores.slice(-SCORE_WINDOW)
	var logs := 0.0
	for score: float in recent:
		logs += log(clampf(score, 1.0, MAX_FINITE_POINTS))
	return exp(logs / float(recent.size()))

func has_typical_score() -> bool:
	return not round_scores.is_empty()

## Rundenschnitt / Blind (0 = kein Wert) - nur noch intern für den Trend.
func cushion(blind: int) -> float:
	if not has_typical_score() or blind <= 0:
		return 0.0
	return typical_score() / float(blind)

## Der Blind, gegen den die Startseite mißt: der dieser Runde.
func cushion_blind() -> int:
	return effective_goal()

## Wachstum je Runde: geometrisches Mittel der Verhältnisse über die letzten TREND_WINDOW
## Runden (0 = weniger als zwei beendete Runden).
func score_growth() -> float:
	if round_scores.size() < 2:
		return 0.0
	var recent := round_scores.slice(-TREND_WINDOW)
	var first := clampf(float(recent[0]), 1.0, MAX_FINITE_POINTS)
	var last := clampf(float(recent[-1]), 1.0, MAX_FINITE_POINTS)
	return pow(last / first, 1.0 / float(recent.size() - 1))

## Wachstum des Hauses: der Schritt in die nächste normale Runde.
func house_growth() -> float:
	return 1.0 + round_growth(1 if in_boss_round else leg_round + 1, bosses_beaten + (1 if in_boss_round and not boss_paid else 0))

## Runden, bis der Rundenschnitt bei diesem Tempo unter den Blind fällt (−1 = voraus oder kein Wert).
func rounds_until_caught() -> int:
	var du := score_growth()
	var pad := cushion(cushion_blind())
	var haus := house_growth()
	if du <= 0.0 or pad <= 0.0 or haus <= du or is_inf(pad):
		return -1
	if pad < 1.0:
		return 0
	return maxi(1, ceili(log(pad) / log(haus / du)))

## Hover des Rundenschnitts: die Rechnung in einem Satz.
func round_average_hint() -> String:
	if not has_typical_score():
		return "Deine typischen Punkte je Runde - stehen nach der ersten geschafften Runde."
	return "Mittel deiner letzten %d Runden, gemessen gegen den Blind dieser Runde (%s): grün über dem 1,5-fachen, gelb knapp darüber, rot darunter." \
		% [mini(SCORE_WINDOW, round_scores.size()), BigNumber.short(cushion_blind())]

## Hover des Trends: wer schneller wächst und, wenn das Haus, wann es dich einholt.
func trend_hint() -> String:
	if score_growth() <= 0.0:
		return "Wie schnell deine Rundenpunkte wachsen gegen den Schritt des Blinds - steht nach zwei geschafften Runden."
	var head := "Deine Rundenpunkte wachsen je Runde %s, der Blind %s" \
		% [BigNumber.factor(score_growth(), 2), BigNumber.factor(house_growth(), 2)]
	var caught := rounds_until_caught()
	if caught < 0:
		return head + " - du bist dem Haus voraus."
	if caught == 0:
		return head + " - das Haus hat dich schon eingeholt."
	return head + " - bei diesem Tempo holt dich das Haus in %d %s ein." % [caught, "Runde" if caught == 1 else "Runden"]

# --- Boss auf Ansage --------------------------------------------------------------

## Liegt ein Boss-Angebot, das angenommen oder aufgeschoben werden muß?
func boss_pending() -> bool:
	return not boss_offer.is_empty()

## Der Lauf ist gewonnen: der letzte Boss ist geschafft.
func run_won() -> bool:
	return bosses_beaten >= BOSS_COUNT

## Der Sieg steht und wartet auf die Wahl: Ende oder Endlos.
func victory_pending() -> bool:
	return run_won() and not endless

## ENDLOS: der gewonnene Lauf geht weiter.
func enter_endless() -> bool:
	if not victory_pending():
		return false
	endless = true
	leg_changed.emit()
	return true

## Boss-Ziel zum laufenden Blind: 250 %, mit Hohen Erwartungen 500 %.
func boss_goal(clause_id := "") -> int:
	if clause_id == "":
		clause_id = boss_clause if in_boss_round else String(boss_offer.get("clause", ""))
	var factor := BOSS_HIGH_GOAL_FACTOR if clause_id == DealClause.HIGH_EXPECTATIONS else BOSS_GOAL_FACTOR
	return floor_to_blind(blind_value * factor)

## Würfelt das Angebot: EINE Kondition, nie die vorige, dazu die Deals des Aufschiebens.
func _roll_boss_offer(rng: RandomNumberGenerator = null) -> void:
	var pool: Array[String] = []
	for clause_id in DealClause.boss_ids():
		if clause_id != last_boss_clause and _clause_offerable(clause_id):
			pool.append(clause_id)
	if pool.is_empty():
		pool = DealClause.boss_ids()
	var clause_id: String = pool.pick_random()
	last_boss_clause = clause_id
	boss_offer = {"clause": clause_id, "goal": boss_goal(clause_id), "deals": roll_deals(rng)}

## Die Deals zum Aufschieben, fertig gewürfelt: was die Karte zeigt, wird gebucht.
## Ohne Cold Storage immer einer von jeder Art, Vorschuß zuerst.
func roll_deals(rng: RandomNumberGenerator = null) -> Array[Dictionary]:
	var j := DEAL_GEMS_JITTER
	var roll := (rng.randf_range(1.0 - j, 1.0 + j) if rng != null else randf_range(1.0 - j, 1.0 + j))
	var gems := roundi(float(DEAL_GEMS_BASE + DEAL_GEMS_STEP * postponed) * roll * (1.0 + pot_deposit_bonus()))
	var out: Array[Dictionary] = [{"kind": DEAL_ADVANCE, "gems": maxi(1, gems)}]
	if rig.lever_deal_allowed():
		out.append({"kind": DEAL_LEVER, "mult": DEAL_MULT_BASE + postponed})
	return out

## Die Deals des liegenden Angebots.
func boss_deals() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.assign(boss_offer.get("deals", []))
	return out

## Kondition ohne Ziel liegt nicht aus.
func _clause_offerable(clause_id: String) -> bool:
	match clause_id:
		DealClause.PENALTY_FEE:
			return not owned_charms.is_empty()
	return true

## ANNEHMEN: die Boss-Runde beginnt, der Blind wächst nicht.
func accept_boss() -> bool:
	if not boss_pending():
		return false
	in_boss_round = true
	boss_paid = false
	boss_clause = String(boss_offer["clause"])
	boss_offer = {}
	round_goal = boss_goal()
	sign_clauses([boss_clause] as Array[String])
	leg_changed.emit()
	return true

## AUFSCHIEBEN mit dem Deal deal_index (Buchung vor dem Licht, alles oder nichts): eine weitere
## normale Runde, der Blind wächst; Vorschuß zahlt sofort ein, Hebel gilt für diese Runde.
func postpone_boss(deal_index := 0, rng: RandomNumberGenerator = null) -> bool:
	if not boss_pending():
		return false
	var deals := boss_deals()
	if not deals.is_empty() and (deal_index < 0 or deal_index >= deals.size()):
		return false
	var deal: Dictionary = deals[deal_index] if not deals.is_empty() else {}
	boss_offer = {}
	postponed += 1
	_enter_normal_round(leg_round + 1)
	last_deal = deal.duplicate()
	match String(deal.get("kind", "")):
		DEAL_ADVANCE:
			last_deal["receipt"] = pot.deposit_value(int(deal["gems"]), rng)
			pot_changed.emit()
		DEAL_LEVER:
			round_gem_mult = int(deal["mult"])
			pot_changed.emit()
	leg_changed.emit()
	return true

## Der zuletzt gewählte Deal {kind, gems | mult, receipt (Vorschuß)}; {} = ohne Deal.
var last_deal: Dictionary = {}
## Hebel der laufenden Runde: jede Hand zahlt so viel mal Gems; advance_round setzt ihn auf 1.
var round_gem_mult := 1

func _enter_normal_round(leg: int) -> void:
	leg_round = leg
	blind_value *= 1.0 + round_growth(leg_round)
	round_goal = floor_to_blind(blind_value)

## Die Etappe für Hub und Boss-Karte als reine Werte.
func leg_state() -> Dictionary:
	var offer := {}
	if boss_pending():
		offer = {"clause": _clause_view(String(boss_offer["clause"])),
			"goal": int(boss_offer["goal"]), "pot_value": pot.value(), "boss_gems": boss_pot_value(),
			"loot": pot.loot.size(), "counts": PotPrize.counts(0 if rig.pot_locked() != "" else
				pot.value_with(rig.take_bonus())),
			"deals": boss_deals()}
	return {"round": round_number, "bosses_beaten": bosses_beaten, "boss_count": BOSS_COUNT,
		"leg": bosses_beaten + 1, "leg_round": leg_round, "leg_rounds": LEG_ROUNDS,
		"postponed": postponed, "rounds_to_offer": maxi(0, LEG_ROUNDS - leg_round),
		"boss_gems": boss_pot_value(), "gem_mult": round_gem_mult,
		"boss_round": in_boss_round, "boss_pending": boss_pending(), "offer": offer,
		"clause": _clause_view(boss_clause) if in_boss_round else {},
		"blind": effective_goal(), "growth_percent": roundi(round_growth(leg_round) * 100.0),
		"next_growth_percent": roundi((house_growth() - 1.0) * 100.0), "won": victory_pending(),
		"endless": endless}

func _clause_view(clause_id: String) -> Dictionary:
	var clause := DealClause.find(clause_id)
	if clause == null:
		return {}
	return {"id": clause.id, "name": clause.display_name,
		"tag": clause.tags[0] if not clause.tags.is_empty() else "", "text": clause.text}

## Setzt Boss-Konditionen in Kraft. Einziger Weg in active_clauses.
func sign_clauses(clause_ids: Array[String]) -> void:
	for clause_id in clause_ids:
		if DealClause.is_valid_id(clause_id):
			active_clauses.append({"id": clause_id, "round": round_number})
	clauses_changed.emit()

## Abrechnung nach dem Boss: seine Kondition verfällt.
func settle_clauses() -> void:
	if active_clauses.is_empty():
		return
	active_clauses.clear()
	clauses_changed.emit()

## Einzige Auflösung "wirkt diese Klausel gerade?": nur in ihrer Boss-Runde.
func _clause_active(clause_id: String) -> bool:
	for entry in active_clauses:
		if entry["id"] == clause_id and int(entry["round"]) == round_number:
			return true
	return false

## Wirkende Konditionen als {id, bonus, scope, text} für die Zeilen am Hub.
func active_clause_sides() -> Array[Dictionary]:
	var sides: Array[Dictionary] = []
	for entry in active_clauses:
		var clause := DealClause.find(entry["id"])
		if clause == null or int(entry["round"]) != round_number:
			continue
		sides.append({"id": clause.id, "bonus": false, "scope": clause.scope, "text": clause.text})
	return sides

# --- Blind und Laden ---------------------------------------------------------------

## Tatsächliches Rundenziel: das GESETZTE Ziel × Galgenfrist.
func effective_goal() -> int:
	return roundi(round_goal * _round_goal_factor_reprieve())

## Abwärts auf Vielfache von BLIND_ROUNDING, mindestens eines davon.
static func floor_to_blind(value: float) -> int:
	var steps := int(floor(clampf(value, 0.0, MAX_BLIND) / float(BLIND_ROUNDING) + 0.000001))
	return maxi(BLIND_ROUNDING, steps * BLIND_ROUNDING)

## Ladenpreis-Faktor (Schwarze Katze, Rabattcode).
func shop_price_factor() -> float:
	return (1.0 - CharmEffects.black_cat_discount(farkle_count, charm_ids())) * rig.shop_price_factor(money)

## Ladenpreis einer Ware; jeder Preisschild-Aufrufer geht hier durch.
func shop_price(base: int) -> int:
	if base <= 0:
		return base
	return maxi(1, roundi(base * shop_price_factor()))

## Fälliger Bar-Einsatz einer Wette.
func side_bet_stake(bet: SideBet) -> int:
	return bet.stake

## Fälliger Paket-Einsatz einer Wette.
func side_bet_stake_packs(bet: SideBet) -> int:
	return bet.stake_packs

## Fälliger Energie-Einsatz einer Wette (⚡).
func side_bet_stake_energy(bet: SideBet) -> int:
	return bet.stake_energy

## Lauf-Daten, mit denen eine Wette ihren Gewinn würfelt.
func side_bet_context() -> Dictionary:
	return {"charm_ids": charm_ids(), "owned_essences": owned_essence_ids(),
		"tier": progress_tier(), SideBet.CTX_POWERBANK_ROOM: powerbank_price() >= 0}

## Frankiermaschine: so viele 1er-Pakete prägt sie am Rundenende - je eines pro
## Meteor der Rundenende-Zeremonie (scene_root treibt Flug und grant).
const STAMP_PACKS := 1

## Würfelt EIN 1er-Gravur-Paket der Frankiermaschine aus (Sorte nach den
## Regal-Gewichten) - noch ohne grant: es liegt erst im Lager, wenn sein Meteor
## angekommen ist.
func roll_stamp_pack() -> Pack:
	return Pack.roll_engraving_pack()

## Neue Glückszahl würfeln und sie in die Beschreibung jedes Lumpensammlers
## schreiben (die Karten-Instanzen, die der Dock live liest).
func _roll_lumpensammler_value() -> void:
	lumpensammler_value = randi_range(1, 6)
	for charm in owned_charms:
		if charm.id == Charm.RAG_COLLECTOR:
			charm.description = Charm.rag_collector_description(lumpensammler_value)

## Füllhorn: räumt die Rundenauszahlung mindestens so viele Überladungs-Stufen,
## fällt je Exemplar ein versiegelter Sonderposten an. Gezählt wird der BALKEN
## (wie beim Überflieger), und der Ort erledigt das "einmal je Runde".
const ENCORE_STAGES := 5

## Bucht die Prämie und liefert je Exemplar sein Paket (leer = nichts). Die Plätze bleiben stehen,
## damit die Zeremonie ihr Exemplar am Dock weiter wiederfindet.
func apply_encore(cleared_stages: int) -> Array[Pack]:
	var granted: Array[Pack] = []
	if cleared_stages < ENCORE_STAGES:
		return granted
	for _i in charm_ids().count(Charm.ENCORE):
		# Das Füllhorn verspricht einen SONDERPOSTEN - kein Katalysator.
		var pack := Pack.roll_special_engraving_pack()
		pack.price = 0  # gefunden, nicht gekauft
		granted.append(pack)
	return grant_packs(granted)

## Rampenlicht: Wird die hervorgehobene Kombination gewertet, wächst sie
## dauerhaft um +5 Basispunkte und +1 Mult - höchstens einmal je Runde.
## true = eingelöst (der Aufrufer spielt die Zeremonie, siehe scene_root).
func claim_spotlight(combo_key: String) -> bool:
	if spotlight_claimed_this_round or combo_key == "" or combo_key != spotlight_combo:
		return false
	spotlight_claimed_this_round = true
	combo_growth[combo_key] = growth_of(combo_key) + Vector2i(SPOTLIGHT_POINTS, SPOTLIGHT_MULT)
	return true

## Dauerhaftes Wachstum einer Kombination (Basispunkte, Mult).
func growth_of(combo_key: String) -> Vector2i:
	return combo_growth.get(combo_key, Vector2i.ZERO)

## Was die Wertung als Grundwert-Zuwachs liest.
func scoring_combo_growth() -> Dictionary:
	return combo_growth.duplicate()

## Wachstum einer Kombination - für die Chip-Anzeige.
func combo_bonus_of(combo_key: String) -> Vector2i:
	return scoring_combo_growth().get(combo_key, Vector2i.ZERO)

## Midashandschuh: jede oben liegende Seite der gewerteten Würfel wird dauerhaft
## Gold (Pool-Instanzen). Liefert die vergoldeten Slots - leer, wenn die Hand
## nicht alle sechs Würfel nutzt oder alles schon Gold war.
func apply_midas_glove(defs: Array[DieDefinition], face_indices: Array[int], participating: Array[int]) -> Array[int]:
	var gilded: Array[int] = []
	if not CharmEffects.midas_applies(charm_ids(), participating.size()):
		return gilded
	for i in participating:
		if i >= defs.size() or i >= face_indices.size():
			continue
		var face: int = face_indices[i]
		if face < 0 or face >= defs[i].materials.size() or defs[i].materials[face] == DieMaterial.GOLD:
			continue
		defs[i].set_face_material(face, DieMaterial.GOLD)
		gilded.append(i)
	if not gilded.is_empty():
		pool_changed.emit()
	return gilded

## Lasurpinsel: läuft der Firnis ins Leere, weil die obere Seite schon Stufe 3 ist,
## fällt ein Stempel desselben Materials der Stufe 2 an - einmal je gewertetem
## Firnis-Würfel und Zug. Liefert die Zahl der Stempel.
func apply_glaze_brush(defs: Array[DieDefinition], face_indices: Array[int],
		participating: Array[int]) -> int:
	if not charm_ids().has(Charm.GLAZE_BRUSH):
		return 0
	var copied := 0
	for i in participating:
		if i >= defs.size() or i >= face_indices.size() or defs[i] == null:
			continue
		if defs[i].essence_id != Essence.VARNISH:
			continue
		var face: int = face_indices[i]
		if face < 0 or face >= defs[i].materials.size():
			continue
		if defs[i].material_level(face) < DieMaterial.MAX_LEVEL:
			continue
		grant_pack(Pack.material_stamp_pack(defs[i].materials[face], 2))
		copied += 1
	return copied

## Rundenzustand der Essenzen: die Hand-Zähler der Runde fangen neu an. Der Phosphor-Speicher NICHT - er sammelt über den ganzen Run.
## Alles hängt am Würfel-Exemplar, also an seiner Instanz-id - eine Def wandert
## nie zwischen Pool-Plätzen.
func roll_essence_round_state() -> void:
	round_trigger_count = 0
	round_crit_count = 0
	round_fumbles = 0
	round_bare_dice = 0

## Gespeicherte Basispunkte dieses Würfel-Exemplars (0 = leer).
func phosphor_store(die: DieDefinition) -> int:
	if die == null or die.essence_id != Essence.PHOSPHORESCENCE:
		return 0
	return int(essence_phosphor_store.get(die.get_instance_id(), 0))

## Gespeicherter Mult dieses Würfel-Exemplars - nur die Leuchtstoffröhre füllt ihn.
func phosphor_mult(die: DieDefinition) -> float:
	if die == null or die.essence_id != Essence.PHOSPHORESCENCE:
		return 0.0
	return float(essence_phosphor_mult.get(die.get_instance_id(), 0.0))

## Bucht die Speicher nach dem Zug: der Beitrag DIESES Zuges kommt oben drauf -
## der Speicher wird nie geleert, er wächst. Der ausgezahlte Stand steckt nicht im
## Beitrag (die Schrittliste misst nach der Auszahlung), er zahlt sich also nie
## selbst nach. breakdown ist die auf echte Slots umgerechnete Schrittliste.
func note_phosphor_stores(defs: Array[DieDefinition], breakdown: Dictionary) -> void:
	var keeps_mult := charm_ids().has(Charm.FLUORESCENT_TUBE)
	for step: Dictionary in breakdown.get("die_steps", []):
		var slot := int(step.get("slot", -1))
		if slot < 0 or slot >= defs.size() or defs[slot] == null:
			continue
		if defs[slot].essence_id != Essence.PHOSPHORESCENCE:
			continue
		var key := defs[slot].get_instance_id()
		essence_phosphor_store[key] = int(essence_phosphor_store.get(key, 0)) \
			+ int(step.get("base_contribution", 0))
		if keeps_mult:
			essence_phosphor_mult[key] = float(essence_phosphor_mult.get(key, 0.0)) \
				+ float(step.get("mult_contribution", 0.0))

## Schreibt die Hand-Zähler der Runde fort (Dunkelkammer, Gewitterfront) und die beste Hand des Laufs.
func note_hand_counters(breakdown: Dictionary) -> void:
	round_trigger_count += maxi(0, int(breakdown.get("triggers", 0)))
	round_crit_count += maxi(0, int(breakdown.get("crits", 0)))
	best_hand = maxf(best_hand, float(breakdown.get("total", 0.0)))

# --- Der Fumble (docs/plan_apparate_und_topf.md, Abschnitt 5) ------------------------

## Anteil der gesammelten Punkte, den ein Fumble kostet (Undo, Fallback, Puffer).
func fumble_loss() -> float:
	return rig.fumble_loss()

## Rundenpunkte nach einem Fumble: halbiert, nie unter dem letzten vollen Balken.
func fumble_points(points: float) -> float:
	# INF − INF wäre NaN: unendlich bleibt unendlich.
	if is_inf(points):
		return points
	var after := points - floorf(points * fumble_loss())
	var floor_at := cumulative_threshold(stages_cleared(points)) if stages_cleared(points) > 0 else 0.0
	return maxf(after, minf(points, floor_at))

## DIE Buchung eines echten Fumbles: Zähler, Aschewolke, Nachbrenner, Trostpreis, Narbe,
## Scherbengeld, Strafgebühr (gewählt, entfernt der Aufrufer per destroy_charm), Punkte, Gems,
## Beute (je Stück mit demselben Anteil). Schornsteinfeger: der erste der Runde ist
## punktfrei, Gems und Beute halbieren sich. Standuhr: die Punkte verdoppeln sich;
## erreichte Balken zählen, Gems bringen sie nie.
## ctx {dice: Array[DieDefinition], faces: Array[int], rng}.
func book_fumble(volcanic: bool, ctx: Dictionary = {}) -> Dictionary:
	var ids := charm_ids()
	var rng: RandomNumberGenerator = ctx.get("rng", null)
	var dice: Array[DieDefinition] = []
	dice.assign(ctx.get("dice", []))
	var faces: Array[int] = []
	faces.assign(ctx.get("faces", []))
	round_fumbles += 1
	farkle_count += 1
	leg_fumbles += 1
	if volcanic:
		ash_fumbles += 1
	_arm_afterburners()
	var minted := CharmEffects.fumble_energy(ids)
	if minted > 0:
		add_energy(minted)
	scar_fumble_dice(dice, faces)
	var shards := CharmEffects.farkle_shard_income(dice.size(), ids)
	if shards > 0:
		add_money(shards)
	var charm_loss := fumble_charm_loss(rng)
	var point_free := CharmEffects.first_fumble_point_free(ids) and not chimney_used_this_round
	if point_free:
		chimney_used_this_round = true
	var before := round_points
	var after := before
	if CharmEffects.farkle_doubles_points(ids) and before > 0.0:
		after = before * 2
	elif not point_free:
		after = fumble_points(before)
	var share := minf(CHIMNEY_POT_LOSS, pot_loss()) if point_free else pot_loss()
	var pot_lost := pot.shatter(share, rng)
	var loot_lost := pot.shatter_loot(share, rng)
	round_points = after
	if after > before:
		pay_overcharge(before, after)
	pot_changed.emit()
	return {"points": after, "lost_points": 0.0 if after >= before else before - after, "pot_lost": pot_lost,
		"loot_lost": loot_lost, "point_free": point_free,
		"energy": minted, "money": shards, "charm_loss": charm_loss}

## Schornsteinfeger: der verziehene Fumble halbiert die Gems.
const CHIMNEY_POT_LOSS := 0.5

## Anteil der Gems (Stücke), den ein Fumble zerstört.
func pot_loss() -> float:
	return rig.pot_loss()

## Neonmarker: die materiallosen Würfel dieses Zuges wachsen in den Rundenzähler.
func note_bare_dice(count: int) -> void:
	round_bare_dice += maxi(0, count)

## Fumble: die Narbe wächst an allen Seiten (faces = obere Seite je Slot, -1 = lag nicht).
func scar_fumble_dice(defs: Array[DieDefinition], faces: Array[int] = []) -> void:
	var scarred := false
	for i in defs.size():
		var die: DieDefinition = defs[i]
		if die == null:
			continue
		var face: int = faces[i] if i < faces.size() else -1
		if EssenceEffects.scars_on_fumble(die.essence_id) and face >= 0 and face < die.faces.size():
			for k in die.faces.size():
				die.faces[k] += EssenceEffects.SCAR_GROWTH
			scarred = true
	if scarred:
		note_pool_changed()

## Erster beteiligter Löschgas-Würfel (-1 = keiner). Er schluckt EINEN Fumble
## je Hand; die Grenze führt der Aufrufer.
func smother_slot(defs: Array[DieDefinition], slots: Array[int]) -> int:
	for i in slots:
		if i >= defs.size() or defs[i] == null:
			continue
		if EssenceEffects.smothers_farkle(defs[i].essence_id):
			return i
	return -1

## Material-Seiten im GANZEN Würfelpool (Inventur) - gezählt wird jede bemalte
## Seite, nicht der Würfel.
func pool_material_faces() -> int:
	var count := 0
	for def: DieDefinition in owned_pool:
		if def == null:
			continue
		for material in def.materials:
			if material != "":
				count += 1
	return count

## Alle Seelen im Besitz - auf Würfeln UND als Seelen-Karte im Lager; Grundlage der
## Unikat-Sperre im Angebot.
func owned_essence_ids() -> Array[String]:
	var ids := pool_essence_ids()
	for pack in owned_packs:
		if pack.targets_die() and not ids.has(pack.essence_id):
			ids.append(pack.essence_id)
	return ids

## Die Seelen auf den Würfeln des Vorrats (Essenz-Charms liegen nur mit ihrer Seele im Pool aus).
func pool_essence_ids() -> Array[String]:
	var ids: Array[String] = []
	for die in owned_pool:
		if die.essence_id != "" and not ids.has(die.essence_id):
			ids.append(die.essence_id)
	return ids

func note_pool_changed() -> void:
	pool_changed.emit()

## Die Ordnung nach einem Umlegen from → to (alte Indizes), wobei die Plätze in fixed
## stehen bleiben. Leer = from oder to ist fest.
static func _order_around(count: int, from: int, to: int, fixed: Array[int]) -> Array[int]:
	var free: Array[int] = []
	for i in count:
		if not fixed.has(i):
			free.append(i)
	var from_at := free.find(from)
	var to_at := free.find(to)
	if from_at < 0 or to_at < 0:
		return [] as Array[int]
	var moved := free[from_at]
	free.remove_at(from_at)
	free.insert(to_at, moved)
	var order: Array[int] = []
	var k := 0
	for i in count:
		if fixed.has(i):
			order.append(i)
		else:
			order.append(free[k])
			k += 1
	return order

## Die Inventar-Sicht der Wett-Auslage: Sorte+Seltenheit -> Anzahl, reine Daten. Nur
## würfelbare Gravur-Pakete zählen - ein Fixinhalt oder Katalysator ist kein Einsatz.
func pack_stock() -> Dictionary:
	var out: Dictionary = {}
	for pack in owned_packs:
		if not _stakeable(pack):
			continue
		var key := SideBet.pack_stock_key(pack.type, pack.rarity)
		out[key] = int(out.get(key, 0)) + 1
	return out

## Was ein Paket-Einsatz nehmen darf: Regalware.
static func _stakeable(pack: Pack) -> bool:
	return Pack.regular(pack)

## Welche Pakete ein Paket-Einsatz WIRKLICH verzehrt: die letzten passenden, typ- und
## seltenheitsgenau. EINE Auswahl - die Buchung nimmt sie, und die Wurf-Anker der Zeremonie
## fragen dieselbe VOR der Buchung.
func stake_packs_for(bet: SideBet) -> Array[Pack]:
	var out: Array[Pack] = []
	if bet.stake_kind != SideBet.Stake.PACKS:
		return out
	var wanted := side_bet_stake_packs(bet)
	for i in range(owned_packs.size() - 1, -1, -1):
		if out.size() >= wanted:
			break
		var pack := owned_packs[i]
		if _stakeable(pack) and pack.type == bet.stake_pack_type \
				and pack.rarity == bet.stake_pack_rarity:
			out.append(pack)
	return out

## Ob der Einsatz einer Wette bezahlbar ist. Steuerwetten sind immer platzierbar -
## sie kosten erst beim Nehmen (und reißen dort ab, siehe tax_side_bets).
func can_place_side_bet(bet: SideBet) -> bool:
	if side_bet_store_blocked(bet):
		return false
	match bet.stake_kind:
		SideBet.Stake.PACKS:
			# Der Knopf NENNT seine Ware, also wird genau sie geprüft - die Werkstatt
			# kann sie mitten in der Wettannahme verbraucht haben.
			return stake_packs_for(bet).size() >= side_bet_stake_packs(bet)
		SideBet.Stake.ENERGY:
			return energy >= side_bet_stake_energy(bet)
		SideBet.Stake.MONEY_PER_HAND, SideBet.Stake.MONEY_PER_DIE:
			return true
	return can_afford(side_bet_stake(bet))

## Zahlt die Wette einen Stempel, braucht sie einen freien Platz im Lager. Ein Paket-Einsatz
## gibt seine Plätze erst beim Setzen frei - er zählt hier mit.
func side_bet_store_blocked(bet: SideBet) -> bool:
	if bet == null or not bet.needs_store_place():
		return false
	var freed := stake_packs_for(bet).size() if bet.stake_kind == SideBet.Stake.PACKS else 0
	return STORE_CAPACITY - owned_packs.size() - store_reserved() + freed < 1

## Platziert eine Nebenwette: Einsatz sofort fällig (Geld, geopferte Pakete
## oder Energie), Auswertung am Rundenende. Ein volles Lager sperrt Wetten mit Karten-Lohn.
func place_side_bet(bet: SideBet) -> void:
	if side_bet_store_blocked(bet):
		return
	bet.paid_money = 0
	bet.paid_energy = 0
	bet.paid_packs.clear()
	match bet.stake_kind:
		SideBet.Stake.PACKS:
			var packs := stake_packs_for(bet)
			bet.paid_packs.assign(packs)
			_consume_packs(packs)
		SideBet.Stake.ENERGY:
			bet.paid_energy = mini(energy, side_bet_stake_energy(bet))
			spend_energy(side_bet_stake_energy(bet))
		SideBet.Stake.MONEY_PER_HAND, SideBet.Stake.MONEY_PER_DIE:
			pass  # Steuerwette: die Rechnung kommt Hand für Hand
		_:
			bet.paid_money = side_bet_stake(bet)
			add_money(-side_bet_stake(bet))
	active_side_bets.append(bet)
	side_bets_changed.emit()

## Zieht die laufende Steuer der Steuerwetten für EINE genommene Hand ein
## (hand_dice = Würfel dieser Hand). Reicht das Geld nicht, verfällt die Wette:
## sie zahlt nichts mehr und ist verloren. Liefert das insgesamt Gezahlte.
func tax_side_bets(hand_dice: int) -> int:
	var paid := 0
	var changed := false
	for bet in active_side_bets:
		if bet.voided:
			continue
		var due := 0
		match bet.stake_kind:
			SideBet.Stake.MONEY_PER_HAND:
				due = side_bet_stake(bet)
			SideBet.Stake.MONEY_PER_DIE:
				due = side_bet_stake(bet) * maxi(hand_dice, 0)
		if due <= 0:
			continue
		changed = true
		if money < due:
			bet.voided = true
			continue
		add_money(-due)
		bet.paid_money += due
		paid += due
	if changed:
		side_bets_changed.emit()
	return paid

## Opfert GENAU diese Pakete (Einsatz einer Paket-Wette). Welche es sind, sagt
## stake_packs_for - hier wird nichts zweitgewählt.
func _consume_packs(packs: Array[Pack]) -> void:
	var removed := false
	for pack in packs:
		var index := owned_packs.find(pack)
		if index >= 0:
			owned_packs.remove_at(index)
			removed = true
	if removed:
		_admit_waiting()
		packs_changed.emit()

## Wertet alle platzierten Wetten gegen die Rundenbilanz aus, schüttet die
## Gewinne aus (Gravuren oder Bargeld je payout_kind) und leert die Auslage.
## Liefert die gewonnenen Wetten für die Auszahlungs-Anzeige.
## Was die Rückversicherung bei der letzten Abrechnung erstattet hat (Anzeige).
var last_side_bet_refund: Dictionary = {}

func resolve_side_bets(result: Dictionary) -> Array[SideBet]:
	var won: Array[SideBet] = []
	last_side_bet_refund = {"money": 0, "energy": 0, "packs": [] as Array[Pack]}
	for bet in active_side_bets:
		if bet.evaluate(result):
			won.append(bet)
			_pay_side_bet(bet, 1.0)
	active_side_bets.clear()
	side_bets_changed.emit()
	return won

## Rückversicherung: Geld, ⚡ und gezahlte Steuer zurück, die geopferten Karten
## (dieselben Exemplare) zurück ins Lager. Eine Erstattung ist keine Einnahme.
func _refund_side_bet(bet: SideBet) -> void:
	if bet.paid_money > 0:
		refund_money(bet.paid_money)
		last_side_bet_refund["money"] = int(last_side_bet_refund["money"]) + bet.paid_money
	if bet.paid_energy > 0:
		var overflow := add_energy(bet.paid_energy)
		last_side_bet_refund["energy"] = int(last_side_bet_refund["energy"]) \
			+ bet.paid_energy - overflow
	if not bet.paid_packs.is_empty():
		var back: Array[Pack] = last_side_bet_refund["packs"]
		for pack in grant_packs(bet.paid_packs):
			if pack != null:
				back.append(pack)
	bet.paid_money = 0
	bet.paid_energy = 0
	bet.paid_packs.clear()

## Schüttet EINEN gewonnenen Einsatz in seiner Ware aus; factor hebt den
## Gewinnwert. JEDES gewährte Paket wird in awarded_packs GEMERKT: die Auszahlungs-Seite hält die Karten
## bis zum Kassieren zurück und zielt dann auf ihre uids.
func _pay_side_bet(bet: SideBet, factor: float) -> void:
	bet.awarded_choice = null
	bet.awarded_packs.clear()
	bet.awarded_pack = null
	match bet.payout_kind:
		SideBet.Payout.MONEY:
			# Quotenblatt hebt NUR das Bargeld.
			add_money(CharmEffects.side_bet_money(bet.reward_money(factor), charm_ids()))
		SideBet.Payout.ENERGY:
			add_energy(bet.reward_energy(factor))  # was nicht paßt, verfällt
		SideBet.Payout.POWERBANK:
			# Inzwischen voll ausgebaut: der Gewinnwert kommt als Energie.
			if powerbank_price() >= 0:
				storage_rows += 1
				energy_changed.emit(energy)
			else:
				add_energy(bet.payout_value(factor) / SideBet.ENERGY_PRICE)
		SideBet.Payout.PART:
			var part := bet.reward_part()
			if part != null:
				stash_part(part)
		SideBet.Payout.CARD_PACK:
			bet.awarded_choice = _award_pack(bet.reward_card_pack(factor), null)
		SideBet.Payout.DICE_PACK:
			bet.awarded_choice = _award_pack(bet.reward_soul_pack(factor), null)
		_:
			# Genau die Karten, die in der Grube lagen.
			for pack in bet.reward_cards(factor):
				bet.awarded_packs.append(grant_pack(pack))
			if not bet.awarded_packs.is_empty():
				bet.awarded_pack = bet.awarded_packs[0]

## Nächste Runde (nur nach einer geschafften, beim Schließen des Ladens): Blind merken, dann
## nach einem Boss eine neue Etappe, nach LEG_ROUNDS Runden das Boss-Angebot (der Blind wächst
## erst mit der Entscheidung), sonst die nächste normale Runde.
func advance_round() -> void:
	# Ein nach dem Boss noch nicht genommener Topf verfällt nie.
	if pot_payout_pending:
		take_pot()
	while blind_history.size() < round_number - 1:
		blind_history.append(floor_to_blind(float(BASE_GOAL)))
	blind_history.append(effective_goal())
	while round_scores.size() < blind_history.size() - 1:
		round_scores.append(0.0)
	round_scores.append(round_points)
	round_points = 0.0
	round_number += 1
	round_gem_mult = 1
	bench_block = clampi(bench_block, 0, maxi(0, block_count() - 1))
	sit_out_block = -1
	if in_boss_round:
		settle_clauses()
		in_boss_round = false
		boss_clause = ""
		postponed = 0
		leg_fumbles = 0
		_begin_rig_leg()
		_enter_normal_round(1)
	elif leg_round >= LEG_ROUNDS:
		_roll_boss_offer()
	else:
		_enter_normal_round(leg_round + 1)
	leg_changed.emit()
	press_changed.emit()  # der Bank-Block kann geklemmt sein

## --- Überladung (Overcharge) --------------------------------------------------

## In der Boss-Runde zählt jede Überladung doppelt fürs Geld, und jede Hand zahlt doppelt in den Topf.
func overcharge_weight() -> int:
	return BOSS_OVERCHARGE_WEIGHT if is_boss_round() else 1

## Geld einer geschafften Runde: der Grundlohn plus je Balken ÜBER dem Blind.
func round_income(stages: int) -> int:
	if stages < 1:
		return 0
	return ROUND_CLEAR_MONEY + OVERCHARGE_MONEY * (stages - 1) * overcharge_weight()

## Energie einer geschafften Runde: eine fürs Schaffen plus eine je Balken über dem Blind.
func round_energy(stages: int) -> int:
	if stages < 1:
		return 0
	return ROUND_CLEAR_ENERGY + OVERCHARGE_ENERGY * (stages - 1)

## Punktebedarf der Stufe (1-basiert): der Blind, dann die Hälfte, dann je das Doppelte.
func stage_size(stage: int) -> float:
	var goal := float(effective_goal())
	if stage <= 1:
		return goal
	return roundf(goal * 0.5 * pow(2.0, stage - 2))

## Kumulative Punktschwelle zum ABSCHLUSS der Stufe (bei Blind 400: 400, 600, 1000, 1800, 3400).
func cumulative_threshold(stage: int) -> float:
	var total := 0.0
	for s in range(1, mini(stage, STAGE_GUARD) + 1):
		total += stage_size(s)
	return total

## Anzahl vollständig gefüllter Überladungs-Stufen bei points; nach oben offen.
func stages_cleared(points: float) -> int:
	var cleared := 0
	var threshold := 0.0
	while cleared < STAGE_GUARD:
		threshold += stage_size(cleared + 1)
		if points < threshold:
			break
		cleared += 1
	return cleared

## Kumulative Stufen-Schwellen im Intervall (old_points, new_points].
func thresholds_crossed(old_points: float, new_points: float) -> Array[float]:
	var crossed: Array[float] = []
	var t := 0.0
	for stage in range(1, STAGE_GUARD + 1):
		t += stage_size(stage)
		if t > new_points:
			break
		if t > old_points:
			crossed.append(t)
	return crossed

## Balken-Fortschritt bei points: aktuelle Stufe (1-basiert), gefüllte Stufen,
## Punkte IN der aktuellen Stufe und deren Größe.
func stage_progress(points: float) -> Dictionary:
	var cleared := stages_cleared(points)
	var current := cleared + 1
	return {"stage": current, "cleared": cleared,
		"into_stage": points - cumulative_threshold(cleared), "stage_size": stage_size(current)}

# --- Der Topf (docs/plan_topf_nach_boss.md) ----------------------------------------

## Gesetzt vom Boss-Sieg, gelöscht von take_pot: nur dann wird genommen.
var pot_payout_pending := false
## Der Rundenlohn des Topfs ist gezahlt (round_cleared_income ist idempotent).
var _round_income_paid := false

## Anteil Wert obendrauf beim Einzahlen (Inkrement).
func pot_deposit_bonus() -> float:
	return rig.deposit_bonus()

## Was die Hand in den Topf bringt, alles außer dem Zufall: (1 + Inkrement) × Boss-Gewicht × Hebel.
func hand_gem_gain() -> float:
	return (1.0 + pot_deposit_bonus()) * float(overcharge_weight()) * float(round_gem_mult)

## Jede genommene Hand zahlt Gems (docs/plan_gems.md): Pot.hand_value über ihre Punkte und das Ziel
## der Runde, × hand_gem_gain × Zufall. Erreicht der Wert einen Hand-Preis, prägt er mit MINT_CHANCE
## EIN Stück der höchsten bezahlten Stufe als Beute, eingezahlt wird der Rest.
## Beleg {value (eingezahlt), added, fused, hand (Wert der Hand), loot ({} = keine), minted (Preis)}.
func pay_hand_gems(hand_points: float, rng: RandomNumberGenerator = null) -> Dictionary:
	var jitter := Pot.GEM_JITTER
	var roll := (rng.randf_range(1.0 - jitter, 1.0 + jitter) if rng != null else randf_range(1.0 - jitter, 1.0 + jitter))
	var worth := Pot.hand_value(hand_points, float(effective_goal()), hand_gem_gain(), roll)
	var loot := {}
	var minted := 0
	var tier := PotPrize.hand_tier(worth)
	if tier >= 0 and PotPrize.MINT_CHANCE > 0.0 \
			and (rng.randf() if rng != null else randf()) < PotPrize.MINT_CHANCE:
		loot = PotPrize.roll_piece(self, tier, rng)
		minted = PotPrize.hand_price(tier)
		pot.add_loot(loot)
	var receipt := pot.deposit_value(worth - minted, rng)
	receipt["hand"] = worth
	receipt["loot"] = loot
	receipt["minted"] = minted
	pot_changed.emit()
	return receipt

## Einzahlung des Bosses: BOSS_POT_GEMS × (1 + Inkrement).
func boss_pot_value() -> int:
	return roundi(float(BOSS_POT_GEMS) * (1.0 + pot_deposit_bonus()))

## Merkt jede in (old_points, new_points] erreichte Überladung EINMAL je Runde (bars_paid) und
## zahlt den Überflieger; den Topf füllt nur pay_hand_gems. Liefert die neu gefüllten Balken.
func pay_overcharge(old_points: float, new_points: float) -> Array[int]:
	var fresh: Array[int] = []
	var reached := stages_cleared(new_points)
	var first := maxi(bars_paid, stages_cleared(old_points)) + 1
	for number in range(first, reached + 1):
		fresh.append(number)
	if reached > bars_paid:
		bars_paid = reached
	last_flyer_payouts = _pay_high_flyer(maxi(0, reached - maxi(first, 2) + 1))
	return fresh

## Überflieger der letzten pay_overcharge, schon gebucht: [{charm_index, charm_id, amount}].
var last_flyer_payouts: Array[Dictionary] = []

## Überflieger: je Exemplar HIGH_FLYER_PER_STAGE je frisch gefülltem Balken über dem Blind bzw. Boss-Ziel.
func _pay_high_flyer(bars: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if bars <= 0:
		return out
	var ids := charm_ids()
	for j in ids.size():
		if ids[j] == Charm.HIGH_FLYER:
			var amount := bars * CharmEffects.HIGH_FLYER_PER_STAGE
			add_money(amount)
			out.append({"charm_index": j, "charm_id": ids[j], "amount": amount})
	return out

## Die geschaffte normale Runde endet: der Wartungsvertrag zahlt.
## Einmal je Runde; {} = schon gezahlt oder Boss-Runde.
func round_cleared_income() -> Dictionary:
	if _round_income_paid or in_boss_round:
		return {}
	_round_income_paid = true
	var income := rig.keep_income()
	if income > 0:
		add_money(income)
	return {"money": income}

## Die Gewinne nach dem Boss, gewürfelt mit pot_payout_pending (PotPrize.roll), von oben nach unten.
var pot_prizes: Array[Dictionary] = []

## Der Topf nach dem Boss-Sieg ({} = nichts wartet): bucht Beute UND Gewinne atomar, gibt die Preise
## der Gewinne vom Wert aus (der Rest bleibt als Gems). Stempel und Seelen
## ins Lager (voll: store_waiting), Module als from_pot nach pending_parts, Charms in freie Projektoren;
## was keinen Platz mehr findet, zahlt seinen Ladenpreis als Geld. Chips werden Geld, Energie geht in die
## Börse (Überlauf verfällt).
func take_pot(rng: RandomNumberGenerator = null) -> Dictionary:
	if not pot_payout_pending:
		return {}
	var loot := pot.clear_loot()
	var prizes := pot_prizes.duplicate()
	var result := pot.spend(PotPrize.spent(prizes), rig.take_bonus(), rng)
	pot_payout_pending = false
	pot_prizes = []
	var money_got := 0
	var energy_got := 0
	var packs: Array[Pack] = []
	var parts: Array[ComboPart] = []
	var uids: Array[int] = []
	var charms_got: Array[String] = []
	for item: Dictionary in loot + prizes:
		match String(item["kind"]):
			PotPrize.ITEM_STAMP, PotPrize.ITEM_SOUL:
				var pack: Pack = item["pack"]
				packs.append(pack)
				uids.append(_stash_pack(pack).pack_uid)
			PotPrize.ITEM_PART:
				if parts_room():
					parts.append(stash_part(item["part"] as ComboPart, false, true))
				else:
					money_got += PotPrize.shop_price(item)
			PotPrize.ITEM_CHARM:
				if _grant_charm(item["charm"] as Charm):
					charms_got.append((item["charm"] as Charm).id)
				else:
					money_got += PotPrize.shop_price(item)
			PotPrize.ITEM_MONEY:
				money_got += int(item["amount"])
			PotPrize.ITEM_ENERGY:
				energy_got += int(item["amount"])
	energy_got -= add_energy(energy_got)
	if money_got > 0:
		add_money(money_got)
	if not packs.is_empty():
		packs_changed.emit()
	if not parts.is_empty():
		pending_parts_changed.emit()
	pot_changed.emit()
	return {"loot": loot, "prizes": prizes, "money": money_got, "energy": energy_got, "packs": packs, "parts": parts, "uids": uids,
		"charms": charms_got, "spent": int(result["spent"]), "left": int(result["left"]),
		"value": int(result["value"])}

## Topf für Körper und Anzeigen: Gems je Stückelung, Wert, Hebel, Beute, Gewinne, Boss-Einzahlung.
## counts: Stücke je Stufe (PotPrize.TIERS, oben zuerst), die der Wert heute nach dem Boss kauft.
func pot_state() -> Dictionary:
	var missing := maxf(0.0, cumulative_threshold(bars_paid + 1) - round_points)
	var take_value := pot.value_with(rig.take_bonus())
	return {"gems": pot.gems.duplicate(), "total": pot.total(), "value": pot.value(),
		"take_value": take_value, "loot": pot.loot.duplicate(), "prizes": pot_prizes.duplicate(),
		"counts": PotPrize.counts(0 if rig.pot_locked() != "" else take_value),
		"gem_mult": round_gem_mult,
		"payout": pot_payout_pending,
		"locked": rig.pot_locked(),
		"missing": missing, "bars_paid": bars_paid,
		"boss_gems": boss_pot_value()}

## --- Energie (⚡) & Schwarzmarkt -----------------------------------------------
## Die Börse ist GEDECKELT; Überlauf verfällt.

## Der Deckel wächst NUR in Fünferschritten, damit eine neue Stufe als "eine Gruppe
## des Energie-Rings erwacht" lesbar ist - nie als krumme Zahl.
const ENERGY_ROW := 5
## Mehr fasst der Ring nicht, was immer den Deckel künftig hebt.
const ENERGY_CAP_LIMIT := 50
## Fünfergruppen, mit denen der Lauf beginnt (Deckel 10).
const START_ENERGY_ROWS := 2

## Zwei gleichwertige Schubfächer; jedes würfelt aus demselben Bestand.
const SECRET_BAYS := 2
## Dazu das BOSS-FACH: es öffnet mit dem ersten Boss-Sieg, zuerst mit einem Projektor.
const SECRET_BAYS_MAX := SECRET_BAYS + 1
## ⚡-Preis eines Schwarzmarkt-Charms je Seltenheit; legendär kostet eine volle Reihe.
const SECRET_CHARM_PRICES := {Charm.RARITY_RARE: 3, Charm.RARITY_LEGENDARY: 5}
## Chance eines Fachs auf einen Charm (selten oder legendär, nie zwei zugleich).
const SECRET_CHARM_CHANCE := 0.35
static var secret_charm_chance := SECRET_CHARM_CHANCE

## Stärken der Sonderposten-Karte: Zellen auf EINER Karte, ⚡-Preis und
## Ziehgewicht. Der Schwarzmarkt verkauft nie mehr als eine Karte auf einmal - je
## stärker, desto seltener.
const SECRET_SPECIAL_GRADES := [
	{"cells": 2, "price": 4, "weight": 3},
	{"cells": 3, "price": 6, "weight": 2},
	{"cells": 4, "price": 8, "weight": 1},
]
## Dasselbe für den POINTER: er kopiert eine ganze Seite, darum fast immer nur ein Pfeil.
const SECRET_POINTER_GRADES := [
	{"cells": 1, "price": 3, "weight": 12},
	{"cells": 2, "price": 5, "weight": 4},
	{"cells": 3, "price": 7, "weight": 1},
]
## Preis des Neuwurfs EINES Fachs - flach, jedes Mal derselbe (seit 2026-11-26 je Fach).
const SECRET_REROLL_BASE := 1
## Was nach Projektor, Powerbank und Charm bleibt: ein Drittel Seelen-Paket „Hinterzimmer“, sonst Sonderbestand.
const SECRET_SOUL_CHANCE := 0.34
## ⚡-Preis des Seelen-Pakets „Hinterzimmer“ (vorläufig).
const SECRET_SOUL_PACK_ENERGY := 6

## Schlüssel eines Angebots (Single Source of Truth wie die id-Konstanten).
const OFFER_KIND := "kind"
const OFFER_ITEM := "item"
const OFFER_PRICE := "price"
const OFFER_SOLD := "sold"
const KIND_CHARM := "charm"
const KIND_ENGRAVING := "engraving"
## Das Seelen-Paket „Hinterzimmer“ (CardPack, secret); gekauft öffnet es sofort.
const KIND_SOUL_PACK := "soul_pack"
## Katalysator-Karte: die zweite Familie des Sonderbestands, also auch die
## zweite Ware des Sonderposten-Platzes.
const KIND_CATALYST := "catalyst"
## Ein Modul (nur die vervielfachenden Schwarzmarkt-Teile).
const KIND_PART := "part"
## Ein Charm-Projektor, OFFER_ITEM ist null.
const KIND_PROJECTOR := "projector"
## Eine Powerbank (+1 Fünfergruppe Energie-Deckel), OFFER_ITEM ist null; nur solange der Speicher wachsen kann.
const KIND_POWERBANK := "powerbank"
const POWERBANK_PRICE_BASE := 4
const SECRET_POWERBANK_CHANCE := 0.3
## Statisch, damit Tests die Auslage festhalten können.
static var secret_powerbank_chance := SECRET_POWERBANK_CHANCE

## Umrechnungskurs des Hinterzimmers: zehn Dollar auf die Energie. Jede Ware, die
## beide Läden führen (die Katalysatoren), preist sich danach, statt eine zweite
## Tabelle zu pflegen.
const SECRET_MONEY_PER_ENERGY := 10
## Anteil der Katalysatoren am Sonderposten-Platz - die Gravur bleibt die Regel.
const SECRET_CATALYST_CHANCE := 0.35

## Eigene Ziehchance eines Moduls im Sonderbestand-Platz.
const SECRET_PART_CHANCE := 0.25

## ⚡-Preis eines Dollar-Preises im Hinterzimmer, aufgerundet und nie unter 1.
static func secret_energy_price(money_price: int) -> int:
	return maxi(1, ceili(float(money_price) / float(SECRET_MONEY_PER_ENERGY)))

var energy: int = 0:
	set(value):
		if energy == value:
			return
		energy = value
		energy_changed.emit(energy)

var secret_rerolls: int = 0

var secret_stock: Array[Dictionary] = []

## Deckel der Börse: START_ENERGY_ROWS Fünfergruppen, plus eine je Powerbank.
func energy_cap() -> int:
	return mini(energy_cap_rows() * ENERGY_ROW, ENERGY_CAP_LIMIT)

func energy_cap_rows() -> int:
	return START_ENERGY_ROWS + storage_rows

## Zusätzliche Fünfergruppen der Börse: Powerbanks des Schwarzmarkts und der Große Speicher.
var storage_rows: int = 0

## ⚡-Preis der nächsten Powerbank, nie über dem Deckel (-1 = der Speicher ist voll ausgebaut).
func powerbank_price() -> int:
	if energy_cap() >= ENERGY_CAP_LIMIT:
		return -1
	return POWERBANK_PRICE_BASE + storage_rows

func _split_energy(minted: int) -> Dictionary:
	var stored := mini(minted, maxi(energy_cap() - energy, 0))
	return {"stored": stored, "overflow": minted - stored}

## Prägt count ⚡ bis zum Deckel und liefert, was nicht mehr hineinpasste -
## dieser Überlauf verfällt (⚡ wird nie zu Geld).
func add_energy(count: int) -> int:
	var split := _split_energy(maxi(count, 0))
	energy += int(split["stored"])
	return int(split["overflow"])

func spend_energy(count: int) -> void:
	energy = maxi(0, energy - count)

## Bucht die Kupfer-Energie eines Zuges: was in die Börse passt, wird geprägt,
## der Rest verfällt. Liefert, was wirklich ankam.
func book_copper_energy(count: int) -> int:
	if count <= 0:
		return 0
	return count - add_energy(count)

## Preis des nächsten Neuwurfs - immer derselbe. Die Hehlerware drückt ihn NICHT.
func secret_reroll_cost() -> int:
	return SECRET_REROLL_BASE

## Fälliger ⚡-Preis EINES Angebots (Hehlerware drückt ihn, nie unter 1). Einzige
## Quelle für Anzeige, Bezahlbarkeit und Abbuchung.
func secret_offer_price(offer: Dictionary) -> int:
	var price := int(offer.get(OFFER_PRICE, 0))
	if price <= 0:
		return price
	if offer.get(OFFER_KIND) == KIND_PART:
		price = CharmEffects.part_price(price, charm_ids())
	price -= CharmEffects.secret_price_cut(charm_ids())

	return maxi(1, price)

## Würfelt NUR Platz index neu, auch einen verkauften; false, wenn die Energie nicht reicht.
func reroll_secret_offer(index: int) -> bool:
	if index < 0 or index >= secret_stock.size():
		return false
	var cost := secret_reroll_cost()
	if energy < cost:
		return false
	spend_energy(cost)

	secret_rerolls += 1
	secret_stock[index] = _secret_offer_for(index)
	secret_stock_changed.emit()
	return true

## Nach einer bestandenen Boss-Runde: verkaufte Schubfächer werden gratis neu bestückt,
## unverkaufte behalten ihre Ware. Liefert, wie viele nachgefüllt wurden.
func restock_sold_secret_offers() -> int:
	var count := 0
	for index in secret_stock.size():
		if bool(secret_stock[index][OFFER_SOLD]):
			secret_stock[index] = _secret_offer_for(index)
			count += 1
	if count > 0:
		secret_stock_changed.emit()
	return count

## Fächer, die der Lauf schon hat.
func secret_bays() -> int:
	return SECRET_BAYS_MAX if bosses_beaten > 0 else SECRET_BAYS

## Der erste Boss-Sieg öffnet das Boss-Fach. Darin liegt ein Projektor, außer ein anderes Fach
## führt ihn schon oder alle Ports sind belegt; danach ist es ein Fach wie jedes.
func _open_boss_bay() -> void:
	if secret_stock.size() >= secret_bays():
		return
	var index := secret_stock.size()
	if projectors < MAX_PROJECTORS and not _secret_listed(KIND_PROJECTOR, index):
		secret_stock.append(_secret_offer(KIND_PROJECTOR, null, projector_price()))
	else:
		secret_stock.append(_secret_offer_for(index))
	secret_stock_changed.emit()

## Ein Stempel oder Seelen-Paket des Schwarzmarkts braucht einen freien Platz im Lager.
func secret_offer_store_blocked(offer: Dictionary) -> bool:
	var item: Variant = offer.get(OFFER_ITEM)
	return item is Resource and takes_store_place(item) and store_full()

## Kauft Platz index; je Auslage einmal, der verkaufte Platz bleibt leer.
func buy_secret_offer(index: int) -> bool:
	if index < 0 or index >= secret_stock.size():
		return false
	var offer := secret_stock[index]
	var price := secret_offer_price(offer)
	if bool(offer[OFFER_SOLD]) or energy < price:
		return false
	# Voller Dock: der Charm-Platz bleibt liegen, die Energie wird nicht abgebucht.
	if offer[OFFER_KIND] == KIND_CHARM and charms_full():
		return false
	if offer[OFFER_KIND] == KIND_PART and not parts_room():
		return false
	if offer[OFFER_KIND] == KIND_PROJECTOR and projectors >= MAX_PROJECTORS:
		return false
	if offer[OFFER_KIND] == KIND_POWERBANK and powerbank_price() < 0:
		return false
	if secret_offer_store_blocked(offer):
		return false
	spend_energy(price)
	match offer[OFFER_KIND]:
		KIND_POWERBANK:
			storage_rows += 1
			energy_changed.emit(energy)  # der Deckel ist gewachsen
		KIND_PROJECTOR:
			_add_projector()
		KIND_CHARM:
			var charm: Charm = offer[OFFER_ITEM]
			_grant_charm(charm)
		KIND_SOUL_PACK:
			# Öffnet sofort; die Wahl wartet in pending_pack_choices.
			_open_pack((offer[OFFER_ITEM] as CardPack).duplicate(), false, null)
		KIND_PART:
			stash_part(offer[OFFER_ITEM] as ComboPart)
		_:
			# Jede versiegelte Ware liegt als fertige Karte im Angebot - sie geht,
			# wie sie ist, also bekommt der Spieler genau das gezeigte Netz.
			grant_pack(offer[OFFER_ITEM] as Pack)
	offer[OFFER_SOLD] = true
	secret_stock_changed.emit()
	return true

func _roll_secret_stock() -> void:
	secret_stock.clear()
	for index in secret_bays():
		secret_stock.append(_secret_offer_for(index))

## Die Ware EINES Fachs, der Reihe nach: Projektor, Powerbank, Charm, Seelen-Paket, Sonderbestand.
## Projektor, Powerbank, Charm und Paket liegen nie in beiden Fächern zugleich.
func _secret_offer_for(index: int) -> Dictionary:
	if projectors < MAX_PROJECTORS and not _secret_listed(KIND_PROJECTOR, index) \
			and randf() < secret_projector_chance:
		return _secret_offer(KIND_PROJECTOR, null, projector_price())
	if powerbank_price() >= 0 and not _secret_listed(KIND_POWERBANK, index) \
			and randf() < secret_powerbank_chance:
		return _secret_offer(KIND_POWERBANK, null, powerbank_price())
	if not _secret_listed(KIND_CHARM, index) and randf() < secret_charm_chance:
		var charm := _secret_charm_offer()
		if not charm.is_empty():
			return charm
	if not _secret_listed(KIND_SOUL_PACK, index) and randf() < SECRET_SOUL_CHANCE:
		return _secret_offer(KIND_SOUL_PACK, CardPack.secret_soul_pack(), SECRET_SOUL_PACK_ENERGY)
	return _secret_special_offer()

## Liegt diese Art unverkauft in einem ANDEREN Fach?
func _secret_listed(kind: String, except_index: int) -> bool:
	for i in secret_stock.size():
		var offer := secret_stock[i]
		if i != except_index and offer.get(OFFER_KIND) == kind and not bool(offer.get(OFFER_SOLD, false)):
			return true
	return false

## Sonderbestand: ein Modul, ein Katalysator oder eine starke Gravur-Karte.
func _secret_special_offer() -> Dictionary:
	if randf() < SECRET_PART_CHANCE:
		return _secret_part_offer()
	if randf() < SECRET_CATALYST_CHANCE:
		var card := _secret_catalyst_offer()
		if not card.is_empty():
			return card
	return _secret_engraving_offer()

## Eine Katalysator-Karte, die nicht schon in der Auslage liegt - zwei gleiche
## Plätze lesen sich als Fehler. Liegen alle, weicht der Platz auf eine
## Gravur aus statt leer zu bleiben.
func _secret_catalyst_offer() -> Dictionary:
	var listed := _secret_catalyst_listed()
	var pool: Array[String] = []
	for id in Pack.catalyst_ids():
		if not listed.has(id):
			pool.append(id)
	if pool.is_empty():
		return {}
	return _secret_catalyst_card(String(pool.pick_random()))

## Die Katalysator-ids, die schon in der Auslage liegen.
func _secret_catalyst_listed() -> Array[String]:
	var listed: Array[String] = []
	for offer in secret_stock:
		if offer[OFFER_KIND] == KIND_CATALYST:
			var shown: Pack = offer[OFFER_ITEM]
			listed.append(shown.catalyst_id)
	return listed

func _secret_catalyst_card(id: String) -> Dictionary:
	return _secret_offer(KIND_CATALYST, Pack.catalyst(id),
		secret_energy_price(Pack.catalyst_price(id)))

## Ein vervielfachendes Modul - nur hier zu haben, Preis in ⚡ aus seinem
## Grundpreis (Supraleiter drückt ihn in secret_offer_price).
func _secret_part_offer() -> Dictionary:
	var part := ComboPart.roll_secret()
	return _secret_offer(KIND_PART, part, secret_energy_price(part.price))

## ⚡-Preis eines Schwarzmarkt-Charms.
static func secret_charm_price(charm: Charm) -> int:
	return int(SECRET_CHARM_PRICES.get(charm.rarity, SECRET_CHARM_PRICES[Charm.RARITY_LEGENDARY]))

## Ein seltener oder legendärer Charm, den der Spieler weder besitzt noch in der Auslage
## hat; legendäre fallen nach ihrem Ziehgewicht seltener. Leer, wenn keiner bleibt.
func _secret_charm_offer() -> Dictionary:
	var taken := owned_charm_ids()
	for offer in secret_stock:
		if offer[OFFER_KIND] == KIND_CHARM:
			var listed: Charm = offer[OFFER_ITEM]
			taken.append(listed.id)
	var pool: Array[Charm] = []
	# Auch das Hinterzimmer führt keinen Essenz-Charm, dessen Seele fehlt.
	for charm in Charm.offerable(Charm.all(), pool_essence_ids()):
		if SECRET_CHARM_PRICES.has(charm.rarity) and not taken.has(charm.id):
			pool.append(charm)
	if pool.is_empty():
		return {}
	var picked := Charm.pick_weighted(pool)
	return _secret_offer(KIND_CHARM, picked, secret_charm_price(picked))

## Eine Gravur aus dem Sonderbestand (Engraving.SPECIAL_IDS), die nicht schon in
## der Auslage liegt - zwei gleiche Plätze zum selben Preis lesen sich als Fehler.
## Sind alle Sonderposten gelistet, sind Wiederholungen erlaubt: ein leerer Platz
## wäre schlechter (wie beim Charm-Platz).
func _secret_engraving_offer() -> Dictionary:
	var listed: Array[String] = []
	for offer in secret_stock:
		if offer[OFFER_KIND] == KIND_ENGRAVING:
			var shown: Pack = offer[OFFER_ITEM]
			listed.append(shown.fixed_engraving.id)
	var pool: Array = []
	for id in Engraving.SPECIAL_IDS:
		if not listed.has(id):
			pool.append(id)
	# Das Netz wird HIER gewürfelt, nicht beim Kauf: gekauft wird, was ausliegt.
	var engraving := Engraving.by_id(Engraving.roll_special_id(pool))
	var grades := SECRET_POINTER_GRADES if engraving.id == Engraving.POINTER \
		else SECRET_SPECIAL_GRADES
	var grade := _roll_special_grade(grades)
	var card := Pack.fixed_engraving_pack(engraving, 1, 0, null, int(grade["cells"]))
	return _secret_offer(KIND_ENGRAVING, card, int(grade["price"]))

## Gewichteter Griff in eine Grad-Tabelle - die stärkste Karte ist der Fund,
## nicht der Regelfall.
func _roll_special_grade(grades: Array = SECRET_SPECIAL_GRADES) -> Dictionary:
	var total := 0
	for grade: Dictionary in grades:
		total += int(grade["weight"])
	var pick := randi() % maxi(total, 1)
	for grade: Dictionary in grades:
		pick -= int(grade["weight"])
		if pick < 0:
			return grade
	return grades[0]

func _secret_offer(kind: String, item: Resource, price: int) -> Dictionary:
	return {OFFER_KIND: kind, OFFER_ITEM: item, OFFER_PRICE: price, OFFER_SOLD: false}

# --- Testhilfen (Testmodus im Einstellungs-Menü) -----------------------------

## Chance je Stufe, eine Seite im Testmodus eine Stufe höher auszuliefern.
const TEST_LEVEL_CHANCE := 0.34

## Belegt jede Seite aller Pool-Würfel mit zufälligen Materialien und Stufen.
## Jeder Würfel bekommt frische Arrays (nie geteilt).
func randomize_all_materials() -> void:
	var ids: Array[String] = []
	for material in DieMaterial.all():
		ids.append(material.id)
	for die in owned_pool:
		var mats: Array[String] = []
		var levels: Array[int] = []
		for i in die.materials.size():
			mats.append(ids.pick_random())
			var level := 1
			while level < DieMaterial.MAX_LEVEL and randf() < TEST_LEVEL_CHANCE:
				level += 1
			levels.append(level)
		die.materials = mats
		die.levels = levels
	pool_changed.emit()

func clear_all_materials() -> void:
	for die in owned_pool:
		var mats: Array[String] = []
		var levels: Array[int] = []
		for i in die.materials.size():
			mats.append("")
			levels.append(0)  # ohne Material keine Stufe
		die.materials = mats
		die.levels = levels
	pool_changed.emit()

## Debug: jede Seite jedes Pool-Würfels bekommt eine Zufallszahl 1..2000.
func debug_randomize_faces(rng: RandomNumberGenerator = null) -> void:
	for die in owned_pool:
		for face in die.faces.size():
			die.faces[face] = rng.randi_range(1, 2000) if rng != null else randi_range(1, 2000)
	pool_changed.emit()

## Verteilt Seelen über den ganzen Pool. Der EINZIGE Weg im Spiel, der eine
## bestehende Essenz überschreibt - angeboren heißt sonst angeboren (siehe
## test_essence_immutability). Ausgeteilt statt gewürfelt: der gemischte Katalog
## wird reihum vergeben, damit alle Raritätsstufen nebeneinander liegen; 30
## Zufallszüge zeigten womöglich keine einzige legendäre Animationsstufe.
func randomize_all_essences() -> void:
	var deck: Array[Essence] = Essence.all()
	deck.shuffle()
	var repeatable: Array[Essence] = []
	for essence in deck:
		if not essence.unique:
			repeatable.append(essence)
	for i in owned_pool.size():
		# Mehr Würfel als Seelen: Unikate bleiben Unikate, der Rest wiederholt.
		var essence: Essence = deck[i] if i < deck.size() else repeatable.pick_random()
		owned_pool[i].essence_id = essence.id
	pool_changed.emit()

## Nimmt jedem Pool-Würfel die Seele.
func clear_all_essences() -> void:
	for die in owned_pool:
		die.essence_id = ""
	pool_changed.emit()

# --- Blöcke: Pool-Sitz i liegt in Block i / BLOCK_SIZE, ein Block ist eine Hand ----
const BLOCK_SIZE := 6

static func block_of(pool_index: int) -> int:
	return pool_index / BLOCK_SIZE

func block_count() -> int:
	return (owned_pool.size() + BLOCK_SIZE - 1) / BLOCK_SIZE

## Die Würfel eines Blocks in Sitz-Ordnung.
func block_dice(block: int) -> Array[DieDefinition]:
	var out: Array[DieDefinition] = []
	var from := block * BLOCK_SIZE
	for i in range(from, mini(from + BLOCK_SIZE, owned_pool.size())):
		if i >= 0:
			out.append(owned_pool[i])
	return out

## Der Pool-Block, den Hand k (0-basiert) spielt; -1 = keine.
func hand_block(k: int) -> int:
	if k < 0 or k >= block_count():
		return -1
	return k

## Der Stapel einer Runde: je Hand die Würfel ihres Blocks, leere Blöcke fehlen, der ausgesetzte
## (Überspannung) auch - außer with_sitting_out (der Vorrat zeigt ihn, gezogen wird er nicht).
func round_blocks(with_sitting_out := false) -> Array:
	var out: Array = []
	var out_block := -1 if with_sitting_out else sitting_out_block()
	for k in block_count():
		var b := hand_block(k)
		if b < 0 or b == out_block:
			continue
		var dice := block_dice(b)
		if not dice.is_empty():
			out.append(dice)
	return out

## Zwei Würfel DESSELBEN Blocks tauschen die Sitze (Anordnung, nie Ersetzung).
func swap_pool(a: int, b: int) -> bool:
	if a == b or a < 0 or b < 0 or a >= owned_pool.size() or b >= owned_pool.size():
		return false
	if block_of(a) != block_of(b):
		return false
	var held := owned_pool[a]
	owned_pool[a] = owned_pool[b]
	owned_pool[b] = held
	pool_changed.emit()
	return true

## Zwei ganze Blöcke tauschen die Plätze.
func swap_blocks(a: int, b: int) -> bool:
	if a == b or a < 0 or b < 0 or a >= block_count() or b >= block_count():
		return false
	var from_a := a * BLOCK_SIZE
	var from_b := b * BLOCK_SIZE
	if from_a + BLOCK_SIZE > owned_pool.size() or from_b + BLOCK_SIZE > owned_pool.size():
		return false
	for k in BLOCK_SIZE:
		var held := owned_pool[from_a + k]
		owned_pool[from_a + k] = owned_pool[from_b + k]
		owned_pool[from_b + k] = held
	# Der ausgesetzte Block reist mit seinen Würfeln.
	sit_out_block = _swapped_block(sit_out_block, a, b)
	sit_out_next = _swapped_block(sit_out_next, a, b)
	pool_changed.emit()
	return true

static func _swapped_block(block: int, a: int, b: int) -> int:
	if block == a:
		return b
	if block == b:
		return a
	return block

# --- Expansions (docs/plan_apparate_und_topf_bau.md) ------------------------------------
# Aufrufreihe je Hand, für RoundEngine und scene_root gleich:
#   begin_hand() → note_throw(pit) → [Neuwurf ohne Verbesserung: Anker, Löschgas, Ankerklausel,
#   Flickenteppich, dann resolve_failed_reroll(...)] → roll_hand_chance(...) → note_take(...).

var rig := ExpansionRig.new()
## Wahl nach Boss 1–2 (ids), nach Boss 3 (gehobene Patches) und Boss 4 (Firmware); leer = keine Wahl offen.
var expansion_offers: Array[String] = []
var firmware_offers: Array[Patch] = []
## Dauerhaftes Shader-Wachstum je Kombination: key -> Vector2(Basis, Mult), mit Bruchteilen.
var shader_growth: Dictionary = {}
## Bericht des letzten Rundenbeginns: {forgiven, money, energy, pot_growth, pot_gems: {Stückelung → int}, pot_added (Wert)}.
var rig_round_begin: Dictionary = {}
## Block der laufenden Hand in der Runde (0..; −1 vor dem ersten Wurf) - der Autopilot liest ihn.
var rig_block := -1
## Der erste Wurf der Runde ist gefallen: die Ansage steht fest.
var rig_round_thrown := false
var _rig_round_ended := false
## Rig-Stand vor dem letzten Neuwurf (Rollback, Undo); {} = kein Neuwurf liegt.
var _throw_snapshot: Dictionary = {}
## Beleg des Topfs, den das Live-System zur neuen Etappe geleert hat ({} = keiner).
var last_leg_pot_cleared: Dictionary = {}
## Letzter Wraparound {from, to} ({} = keiner seit Rundenbeginn).
var last_wraparound: Dictionary = {}

## Zufall des Rigs: aus dem globalen Generator geseedet, damit seed(n) einen Lauf wiederholt.
static func _rig_rng(rng: RandomNumberGenerator) -> RandomNumberGenerator:
	if rng != null:
		return rng
	var fresh := RandomNumberGenerator.new()
	fresh.seed = randi()
	return fresh

func _check_wraparound() -> void:
	if not rig.wraparound_ready(money):
		return
	var before := money
	money = rig.apply_wraparound(money)
	last_wraparound = {"from": before, "to": money}
	expansions_changed.emit()

## Hand-weite ctx-Schlüssel der Expansions; {} ohne Expansion - dann kostet die Wertung nichts.
func rig_score_ctx() -> Dictionary:
	if rig.is_empty():
		return {}
	return {DiceScoring.CTX_RIG: rig, DiceScoring.CTX_RIG_FACTS: {"gems": pot.value(),
		"postponed": postponed, "money": money, "block": maxi(0, rig_block), "shader": shader_growth}}

# --- Erwerb ---

## Fakten für die Wahl nach dem Boss: Material-Seiten, Quarz-Seiten und Quellen erneuter Auslösungen.
func expansion_facts() -> Dictionary:
	var materials := 0
	var quartz := 0
	var retriggers := 0
	for def: DieDefinition in owned_pool:
		if def == null:
			continue
		if EssenceEffects.activation_factor(def.essence_id) > 1 or RETRIGGER_SOULS.has(def.essence_id):
			retriggers += 1
		for face in def.faces.size():
			if face < def.materials.size() and def.materials[face] != "":
				materials += 1
			if face < def.materials.size() and def.materials[face] == DieMaterial.QUARTZ:
				quartz += 1
				retriggers += 1
	for charm_id in owned_charm_ids():
		if RETRIGGER_CHARMS.has(charm_id):
			retriggers += 1
	for key in combo_parts:
		for part in parts_of(key):
			if part != null and (RETRIGGER_PARTS.has(part.id) or part.overtime > 0):
				retriggers += 1
	return {"materials": materials, "quartz": quartz, "retriggers": retriggers}

const RETRIGGER_CHARMS: Array[String] = [Charm.ECHO_CHAMBER, Charm.TAIL_LIGHT, Charm.SIX_PACK,
	Charm.MAGIC_CARD, Charm.RABBITS_FOOT, Charm.FOUR_LEAF_CLOVER, Charm.AMALGAM, Charm.CAMOUFLAGE]
const RETRIGGER_SOULS: Array[String] = [Essence.OXYGEN, Essence.SOLAR_WIND, Essence.LIGHT_PILLAR,
	Essence.MIDNIGHT_SUN]
const RETRIGGER_PARTS: Array[String] = [ComboPart.RELAY, ComboPart.OUTPUT_STAGE, ComboPart.PARALLEL_CIRCUIT]
## Firmware-Wahl nach Boss 4.
const FIRMWARE_OFFERS := 3
## Bis zu diesem Boss gibt es eine Expansion (eine je Boss bis zum Höchstbesitz).
const EXPANSION_BOSSES := ExpansionRig.MAX_OWNED
## Dieser Boss bietet einen Patch gehobener Seltenheit (ab BOSS_PATCH_RARITY) über den Weg der Firmware.
const PATCH_BOSS := EXPANSION_BOSSES + 1
const BOSS_PATCH_RARITY := Patch.Rarity.RARE
const FIRMWARE_BOSS := PATCH_BOSS + 1

func _roll_rig_offers(rng: RandomNumberGenerator) -> void:
	expansion_offers.clear()
	firmware_offers.clear()
	if bosses_beaten <= EXPANSION_BOSSES:
		expansion_offers = rig.offers(expansion_facts(), _rig_rng(rng))
	elif bosses_beaten == PATCH_BOSS:
		firmware_offers = rig.roll_boss_patches(FIRMWARE_OFFERS, BOSS_PATCH_RARITY, _rig_rng(rng))
	elif bosses_beaten == FIRMWARE_BOSS:
		firmware_offers = rig.roll_firmware(FIRMWARE_OFFERS, _rig_rng(rng))
	expansions_changed.emit()

## Was der Boss k als Wahl gibt: "expansion", "patch", "firmware" oder "" (Finale).
static func boss_choice_kind(boss: int) -> String:
	if boss <= EXPANSION_BOSSES:
		return "expansion"
	if boss == PATCH_BOSS:
		return "patch"
	if boss == FIRMWARE_BOSS:
		return "firmware"
	return ""

## Der Lohn-Name des Bosses k für Karte und Hub.
static func boss_reward_name(boss: int) -> String:
	if boss < 1:
		return ""
	if boss > BOSS_COUNT:
		return "Topf"
	match boss_choice_kind(boss):
		"expansion":
			return "Expansion"
		"patch":
			return "Seltener Patch"
		"firmware":
			return "Firmware"
	return "Finale"

func take_expansion(expansion_id: String) -> bool:
	if not expansion_offers.has(expansion_id) or rig.add(expansion_id) == null:
		return false
	expansion_offers.clear()
	expansions_changed.emit()
	return true

## Firmware der Boss-Wahl stecken; bei voller Expansion muß slot den Patch nennen, der weicht.
func take_firmware(index: int, slot := -1) -> bool:
	if index < 0 or index >= firmware_offers.size():
		return false
	var patch := firmware_offers[index]
	if rig.install_error(patch, slot) != "":
		return false
	rig.install(patch, slot)
	firmware_offers.clear()
	expansions_changed.emit()
	return true

## Grund, warum dieser Patch nicht steckt ("" = er steckt; für Kauf und Wahl).
func patch_refusal(patch: Patch, slot := -1) -> String:
	return rig.install_error(patch, slot)

## Kauf aus dem Patch-Feld: zahlen und sofort stecken (voll: slot nennt den, der weicht).
func buy_patch(patch: Patch, price: int, slot := -1) -> bool:
	if patch == null or not can_afford(price) or rig.install_error(patch, slot) != "":
		return false
	add_money(-maxi(price, 0))
	rig.install(patch, slot)
	expansions_changed.emit()
	return true

# --- Runde, Etappe, Hand ---

func _begin_rig_round() -> void:
	rig_block = -1
	rig_round_thrown = false
	_rig_round_ended = false
	_throw_snapshot = {}
	last_wraparound = {}
	rig_round_begin = {}
	if rig.is_empty():
		rig.begin_round()
		return
	var rng := _rig_rng(null)
	var report := rig.begin_round({"money": money, "pot_filled": not pot.is_empty()}, rng)
	var credit := int(report["forgiven"]) + int(report["money"])
	if credit != 0:
		add_money(credit)
	if int(report["energy"]) > 0:
		add_energy(int(report["energy"]))
	# Archiv: der Zuwachs ist Wert, neu gestückelt.
	var added := floori(pot.value() * float(report["pot_growth"]) + 0.000001)
	report["pot_gems"] = pot.add_value(added, rng)
	pot.fuse()
	report["pot_added"] = added
	if added > 0:
		pot_changed.emit()
	rig_round_begin = report
	expansions_changed.emit()

## Geld der Expansions am Rundenende, EINMAL je Runde gebucht: [{patch, expansion, name, money}].
func round_end_rig_income() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _rig_round_ended or rig.is_empty():
		return out
	_rig_round_ended = true
	for entry in rig.end_round():
		var patch := Patch.make(String(entry["patch"]))
		out.append({"patch": entry["patch"], "expansion": patch.expansion if patch != null else "",
			"name": Patch.name_of(String(entry["patch"])), "money": int(entry["money"])})
		add_money(int(entry["money"]))
	expansions_changed.emit()
	return out

## Neue Etappe nach dem Boss: das Live-System beginnt mit leerem Topf.
func _begin_rig_leg() -> void:
	last_leg_pot_cleared = {}
	if rig.pot_clears_on_leg() and not pot.is_empty():
		last_leg_pot_cleared = pot.clear()
		pot_changed.emit()

## Vor dem ersten Wurf jedes Blocks.
func begin_hand() -> void:
	rig.begin_hand()
	_throw_snapshot = {}

# --- Wurf: Hot-Swap, Plug and Play, Dauerlast ---

## Ein Wurf ist gelandet, VOR der Fumble-Prüfung. pit: {defs: Array (je Platz), faces_before, faces:
## Array[int] (je Platz, −1 = leer), thrown, kept: Array[int], first_throw, anchored: bool,
## order: Array[int], rng}. Bucht die Auslösungen (Geld, Energie, Wachstum, Guthaben der Hand).
## {fires: [{slot, face, value, value_after, base, mult, crit, money, energy, chained}],
##  booking: {money, energy, base, mult, crits, growth: {slot: augen}, carry}}.
func note_throw(pit: Dictionary) -> Dictionary:
	var first := bool(pit.get("first_throw", false))
	if first:
		rig_block += 1
		rig_round_thrown = true
		_throw_snapshot = {}
	else:
		_throw_snapshot = rig.snapshot()
	var fires: Array[Dictionary] = []
	var out := {"fires": fires, "booking": {}}
	if not rig.has(Expansion.HOT_SWAP) or bool(pit.get("anchored", false)):
		return out
	var thrown: Array[int] = []
	thrown.assign(pit.get("thrown", []))
	var kept: Array[int] = []
	kept.assign(pit.get("kept", []))
	var slots := rig.reroll_slots(thrown, kept, first)
	if slots.is_empty() and first:
		return out
	var defs: Array = pit.get("defs", [])
	var faces_before: Array = pit.get("faces_before", [])
	var faces_now: Array = pit.get("faces", [])
	var order: Array = pit.get("order", [])
	if order.is_empty():
		order = slots
	var rng := _rig_rng(pit.get("rng", null))
	var chain: Dictionary = {}
	if rig.has(Expansion.RECURSION) and not slots.is_empty():
		var retriggers := {}
		for s in slots:
			retriggers[s] = 1
		chain = rig.roll_recursion(retriggers, order, rng)
	var none: Array[String] = []
	var swaps: Array = []
	var money_in := 0
	var energy_in := 0
	var growth := {}
	var changed := false
	for s in slots:
		var def: DieDefinition = defs[s] if s < defs.size() else null
		var face := int((faces_now if first or kept.has(s) else faces_before)[s]) if s < faces_now.size() else -1
		if def == null or face < 0 or face >= def.faces.size():
			continue
		var repeats := 1 + int(chain.get("extra", {}).get(s, 0)) + int(chain.get("all_again", 0))
		for k in repeats:
			var value: int = def.faces[face]
			var material: String = def.materials[face] if face < def.materials.size() else ""
			var level := MaterialEffects.face_level(def, face)
			var base := value + MaterialEffects.base_once_for(material, none, level, value)
			var mult := float(MaterialEffects.mult_once_for(material, value, none, level))
			var crit := MaterialEffects.mult_crit_once_for(material, value, none, level)
			var gold := MaterialEffects.gold_money_once_for(material, level, value, 0, none)
			var copper := MaterialEffects.copper_energy_once_for(material, level, none)
			def.faces[face] = MaterialEffects.mutate_value_once(value, material, none, level, none)
			changed = changed or def.faces[face] != value
			money_in += gold
			energy_in += copper
			swaps.append({"slot": s, "base": base, "mult": mult, "crits": [crit] if not is_equal_approx(crit, 1.0) else [],
				"eyes": value, "die": def.get_instance_id()})
			fires.append({"slot": s, "face": face, "value": value, "value_after": def.faces[face], "base": base,
				"mult": mult, "crit": crit, "money": gold, "energy": copper, "chained": k > 0})
	var booking := rig.note_swap(swaps, 0 if first else thrown.size())
	money_in += int(booking["money"])
	for s in booking["growth"]:
		growth[s] = int(growth.get(s, 0)) + int(booking["growth"][s])
	if not chain.is_empty():
		var depth := rig.sum(Patch.STACK_DEPTH) * int(chain.get("links", 0))
		rig.carry["mult"] += depth
		booking["mult"] = float(booking["mult"]) + depth
		rig.loop_count += int(chain.get("counted", 0))
		for links in chain.get("chains", []):
			money_in += floori(rig.sum(Patch.RETURN_VALUE) * maxi(0, int(links) - 2) + 0.000001)
		var grow := floori(rig.sum(Patch.BASE_CASE) + 0.000001)
		var misses: Dictionary = chain.get("misses", {})
		for s in misses:
			if grow > 0:
				growth[s] = int(growth.get(s, 0)) + grow * int(misses[s])
	for s in growth:
		var def: DieDefinition = defs[s] if int(s) < defs.size() else null
		var face := int((faces_now if first or kept.has(int(s)) else faces_before)[s])
		if def != null and face >= 0 and face < def.faces.size():
			def.faces[face] += int(growth[s])
			changed = true
	if money_in != 0:
		add_money(money_in)
	if energy_in > 0:
		add_energy(energy_in)
	if changed:
		note_pool_changed()
	out["booking"] = {"money": money_in, "energy": energy_in, "base": booking["base"], "mult": booking["mult"],
		"crits": booking["crits"], "growth": growth, "carry": rig.carry.duplicate(true)}
	expansions_changed.emit()
	return out

# --- Fumble: Undo, Rollback, echter Fumble ---

## Der Neuwurf hat nicht verbessert und nichts davor hat verziehen. Undo vor Rollback, sonst der
## echte Fumble (book_fumble). ctx wie book_fumble, dazu thrown_eyes (Augen der neu geworfenen
## Würfel, für Diff). {kind: "undo" | "rollback" | "fumble", ...}: bei undo/rollback stellt der
## Aufrufer Werte, Seiten und gehaltene Würfel wie VOR dem Neuwurf her und hängt bei fork den Block
## hinten an; {money, fork, base, mult}. Gems bleiben.
## Bei fumble: der Beleg von book_fumble.
func resolve_failed_reroll(volcanic: bool, ctx: Dictionary = {}) -> Dictionary:
	var facts := {"thrown_eyes": int(ctx.get("thrown_eyes", 0))}
	var kind := ""
	var result := {}
	if rig.undo_ready():
		rig.restore(_throw_snapshot)
		result = rig.use_undo(true, facts)
		kind = "undo"
	elif rig.rollback_ready():
		rig.restore(_throw_snapshot)
		result = rig.use_rollback(facts)
		kind = "rollback"
	if kind == "":
		var booking := book_fumble(volcanic, ctx)
		booking["kind"] = "fumble"
		return booking
	_throw_snapshot = {}
	if int(result["money"]) > 0:
		add_money(int(result["money"]))
	expansions_changed.emit()
	return {"kind": kind, "money": int(result["money"]), "fork": bool(result["fork"]),
		"base": float(result["base"]), "mult": float(result["mult"])}

## Darf der letzte Neuwurf von Hand zurückgenommen werden (Firmware Undo)?
func undo_available() -> bool:
	return not _throw_snapshot.is_empty() and rig.undo_ready()

## Undo von Hand: kostet nichts, Gems bleiben. Der Aufrufer stellt den Tisch wie vor
## dem Neuwurf her. {} = nicht erlaubt, sonst {kind: "undo", manual: true, money: 0}.
func undo_reroll() -> Dictionary:
	if not undo_available():
		return {}
	rig.restore(_throw_snapshot)
	_throw_snapshot = {}
	rig.use_undo(false)
	expansions_changed.emit()
	return {"kind": "undo", "manual": true, "money": 0}

# --- Nehmen ---

## Würfelt beim Nehmen EINMAL Threading und Rekursion; das Ergebnis reist als
## ctx[DiceScoring.CTX_RIG_PLAN] durch alle gespiegelten Läufe. Parameter und Slots wie
## best_hand (Auswahl). {} ohne Rig, sonst {extra: {slot: n}, chain, threads}.
func roll_hand_chance(key: String, values: Array[int], materials: Array[String], ctx: Dictionary,
		rng: RandomNumberGenerator = null) -> Dictionary:
	if DiceScoring.rig_of(ctx) == null or key == DiceScoring.NO_HAND:
		return {}
	var counts := DiceScoring.firing_counts(key, values, charm_ids(), materials, scoring_parts(), ctx)
	var order: Array = counts["order"]
	rng = _rig_rng(rng)
	var threads := rig.thread_quartz(counts["hits"], rng)
	var retriggers := {}
	for slot in order:
		retriggers[slot] = int(counts["counts"].get(slot, 1)) - 1 + int(threads.get(slot, 0))
	var chain := rig.roll_recursion(retriggers, order, rng)
	var extra := {}
	for slot in order:
		var n := int(threads.get(slot, 0)) + int(chain["extra"].get(slot, 0)) + int(chain["all_again"])
		if n > 0:
			extra[slot] = n
	return {"extra": extra, "chain": chain, "threads": threads}

## Nach apply_take_effects: schreibt den Rig-Zustand fort und bucht Geld (Belohnung, Rückgabewert),
## Basisfall-Wachstum, Installer-Quarz und dauerhaftes Shader-Wachstum. breakdown ist auf echte
## Slots umgerechnet, defs/faces gelten je Platz. {money, growth: {slot: augen}, installs: [slot], shader}.
func note_take(key: String, breakdown: Dictionary, defs: Array[DieDefinition], faces: Array[int]) -> Dictionary:
	var out := {"money": 0, "growth": {}, "installs": [], "shader": {}}
	_throw_snapshot = {}
	if rig.is_empty():
		return out
	var info: Dictionary = breakdown.get("rig", {})
	var facts := {"block": maxi(0, rig_block), "chain": info.get("chain", {}), "install": info.get("install", {})}
	var noted := rig.note_hand(key, float(breakdown.get("base", 0)), float(breakdown.get("mult", 1.0)), facts)
	out["money"] = int(noted["money"])
	if out["money"] > 0:
		add_money(out["money"])
	var changed := false
	for slot in noted["growth"]:
		var i := int(slot)
		if i < defs.size() and defs[i] != null and i < faces.size() and faces[i] >= 0:
			defs[i].faces[faces[i]] += int(noted["growth"][slot])
			out["growth"][i] = int(noted["growth"][slot])
			changed = true
	for install: Dictionary in noted["installs"]:
		var i := int(install["slot"])
		if i < defs.size() and defs[i] != null and i < faces.size() and faces[i] >= 0 \
				and faces[i] < defs[i].materials.size() and defs[i].materials[faces[i]] == "":
			defs[i].set_face_material(faces[i], DieMaterial.QUARTZ, 1)
			out["installs"].append(i)
			changed = true
	var growth_all: Dictionary = info.get("growth_all", {})
	for k in growth_all:
		shader_growth[k] = shader_growth.get(k, Vector2.ZERO) + growth_all[k]
	out["shader"] = growth_all.duplicate()
	if changed:
		note_pool_changed()
	expansions_changed.emit()
	return out

## Shader-Wachstum einer Kombination fürs Anzeigen, als Vector2.
func shader_growth_of(combo_key: String) -> Vector2:
	return shader_growth.get(combo_key, Vector2.ZERO)

# --- Ansage (Prognose, Monochrom) ---

func call_needed() -> int:
	return rig.call_needed()

## Fehlt die Ansage? Dann darf der erste Wurf der Runde nicht fallen.
func call_pending() -> bool:
	return rig.call_pending()

## Ansage per Kombi-Chip, änderbar bis zum ersten Wurf; gedrosselte Kombinationen gehen nicht.
func announce(keys: Array) -> bool:
	if rig_round_thrown or rig.call_needed() == 0:
		return false
	for k in keys:
		if throttled_combos.has(String(k)):
			return false
	if not rig.set_calls(keys):
		return false
	expansions_changed.emit()
	return true

## Ansage des Autopiloten für die laufende Hand ("" ohne).
func autopilot_call() -> String:
	return rig.autopilot_call(maxi(0, rig_block))

func monochrome_pending() -> bool:
	return rig.mono_needed()

## Monochrom wählt einmal, beim Einstecken, und bleibt dann stehen.
func choose_monochrome(key: String) -> bool:
	if not rig.mono_needed() or not rig.set_mono(key):
		return false
	expansions_changed.emit()
	return true

# --- Anzeige ---

## Die drei Plätze rechts der Grube: {id ("" = Deckel), slots: [{id, rarity, firmware} | {}], armed, digits, alarm}.
func expansion_field_state() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in ExpansionRig.MAX_OWNED:
		if i >= rig.owned.size():
			out.append({"id": "", "slots": [], "armed": false, "digits": "", "alarm": false})
			continue
		var e := rig.owned[i]
		var slots: Array = []
		for p in e.slots:
			slots.append({} if p == null else {"id": p.id, "rarity": p.rarity, "firmware": p.is_firmware})
		var armed := false
		var digits := ""
		var alarm := false
		match e.id:
			Expansion.ROLLBACK:
				armed = rig.rollback_ready() or rig.undo_ready()
			Expansion.OVERFLOW:
				digits = str(money) if money < 0 else ""
				alarm = money < 0
			Expansion.PROGNOSE:
				alarm = rig.call_pending()
			Expansion.SHADER:
				alarm = rig.mono_needed()
			Expansion.BACKUP:
				armed = rig.pot_locked() == ""
		out.append({"id": e.id, "slots": slots, "armed": armed, "digits": digits, "alarm": alarm})
	return out
