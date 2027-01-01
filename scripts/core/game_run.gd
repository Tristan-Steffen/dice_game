class_name GameRun
extends RefCounted
## Persistenter Zustand eines Spiellaufs: Geld, Würfel-Pool, Charms, Gravuren,
## Etappen. Reine Daten + Ökonomie, keine Nodes; UI mutiert den
## Zustand nur über die Methoden hier und hört auf die Signale.

signal money_changed(money: int)
signal charms_changed
signal packs_changed
## Die Steckplätze einer Reihe haben sich geändert (Einbau, Umstecken, Wachstum).
signal combo_parts_changed(row: int)
signal pending_parts_changed
signal side_bets_changed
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
## Topf: Beute oder Fumble-Preis haben sich geändert.
signal pot_changed
## Etappe: Balken, Einsätze, Blockwahl oder wartende Punkte haben sich geändert.
signal stage_changed
## Expansions und Patches (Welle 2).
signal expansions_changed

## BLOCK_COUNT Blöcke zu BLOCK_SIZE, jeder spielt USES_PER_BLOCK Hände je Etappe.
const BLOCK_COUNT := 3
## Reihen des Vorrats: die über BLOCK_COUNT stehen als leere Kassetten da, bis die Zahl der Blöcke einstellbar ist.
const BLOCK_SEATS := 5
const POOL_SIZE := BLOCK_COUNT * BLOCK_SIZE
const USES_PER_BLOCK := 2
const START_MONEY := 25  # [U]
## Grundeinkommen je gewonnener Etappe. [U]
const STAGE_INCOME := 10
## Je PROJEKTOR ein Charm-Platz; jeder hängt an einem der USB-Ports des Tisches.
const START_PROJECTORS := 3
const MAX_PROJECTORS := 10
## ⚡-Preis je Projektor im Schwarzmarkt: Schritt × (schon dazugekommene + 1).
const PROJECTOR_PRICE_STEP := 5
const SECRET_PROJECTOR_CHANCE := 0.15
## Statisch, damit Tests die Auslage festhalten können.
static var secret_projector_chance := SECRET_PROJECTOR_CHANCE
const TIER_MAX := 10

## Feste Shop-Platzzahlen: drei Charms und vier Paket-Plätze in festen Bahnen
## (SHOP_PACK_LANES). Mit der Stufe wächst nur die Qualität.
const SHOP_CHARM_SLOTS := 3
## Ohne Expansions steht auf dem Platz des Patch-Felds ein weiterer Charm.
const SHOP_PATCH_SEAT_CHARMS := 1
const SHOP_PACK_PLACES := 4

## LADENSTUFE: 1 + so viel je gewonnener Etappe (shop_tier): 1, 3, 5, 7, 9, 10. Ungemessen.
const SHOP_TIERS_PER_STAGE := 2

## Ab dieser Ladenstufe führt auch das normale Regal Sonderposten - vorher
## gibt es sie einzig im Hinterzimmer.
const SHOP_SPECIAL_TIER := 5
## Chance je Auslage, dass einer dabei ist: es gilt die höchste erreichte Stufe.
const SHOP_SPECIAL_CHANCE := {5: 0.25, 7: 0.4, 9: 0.55}

## Schwellen der Ladenstufe.
const TIER_CHEAP_FLIP := 9    # halbierte Nachschub-Gebühr

var money: int = 0:
	set(value):
		money = value
		money_changed.emit(money)

# --- Etappe ---
## Die laufende oder zuletzt gespielte Etappe; null = der Eröffnungsladen.
var stage: Stage = null
## Nummer der laufenden bzw. nächsten Etappe (1..); bis begin_stage die der gerade gewonnenen.
var stage_number := 1
var stages_won := 0
# --- Ziele, Angebote, Prestige (docs/plan_ziele_angebote_prestige.md) ---
## Level je abgeschlossenem Viertel, gebucht mit dem Sieg seiner Ziel-Etappe; der Zähler beginnt danach bei 0.
var quarter_levels: Array[int] = []
## Angenommene Änderungen des Laufziels; Nachlaß nur für das anstehende Viertel.
var run_goal_shift := 0
var goal_relief := 0
## Das offene Angebot (RunOffer.roll), {} = keines. Es liegt ab take_pot aus.
var offer: Dictionary = {}
## Hergegebene Blöcke: sie spielen und prägen in diesem Lauf nicht mehr.
var retired_blocks: Array[int] = []
## Beim Laufbeginn eingefroren: Aufwertungen (Upgrade-id -> Stufe), Wege (ItemPath-Schlüssel -> Schritt), Startsatz, Zusagen und die Stufe
## der Startkosten.
var perks: Dictionary = {}
var paths: Dictionary = {}
var start_set := StartSet.NORMAL
var promised: Array[String] = []
## Zusagen, die in diesem Lauf schon auslagen; jede gilt einmal.
var promises_laid: Array[String] = []
## Eröffnungspaket: im Eröffnungsladen ist noch ein Paket gratis.
var opening_free_pack := false
var cost_step := 0
## Was jedes Ding beitrug (Wahlen nach dem Lauf).
var usage := UsageMeter.new()
## Was ein Charm in diesem Lauf zahlte (Straßenmusiker, Zinsgroschen): Charm-id -> Dollar.
var path_paid: Dictionary = {}
## Prestige-Angebote: erfüllte, und ob eines auf das nächste Ziel wartet. paid: der Lauf hat ausgezahlt.
var prestige_deals := 0
var prestige_pending := false
var prestige_paid := false
## In diesem Lauf dazugekommene Projektoren, ohne die des Laufbeginns und ohne Abzug hergegebener: der Preis des nächsten.
var projectors_gained := 0
## Übrige Einsätze je Block und der Block der nächsten bzw. laufenden Hand (-1 = keiner gewählt).
var block_uses: Array[int] = []
var chosen_block := -1
## Der erste Wurf der Hand liegt: Blockwahl und Beenden sind gesperrt.
var hand_open := false
## Die ZUGABE ist offen: alle Einsätze sind gespielt, jeder spielende Block hat noch einen, zusammen sind sie EINE Hand.
var encore_open := false
## Neuwürfe der liegenden Hand; ein zurückgenommener zählt nicht.
var hand_rerolls := 0
## Genommene Hände der Etappe und ihre Punkte zusammen, auch verfallene.
var hands_taken := 0
var stage_points := 0.0
## Jede verbrauchte Hand der Etappe in Folge: {points, fumble, bar (Fumble: -1), levels}. Bleibt bis zur nächsten Etappe stehen.
var hand_log: Array[Dictionary] = []
## Jede gewonnene Etappe des Laufs, Platz = Nummer − 1: {levels, hands (ihr hand_log)}.
var stage_history: Array[Dictionary] = []
## Höchste Punktzahl einer einzelnen Hand im Lauf.
var best_hand: float = 0.0
## Gewertete Kombinationen des Laufs -> wie oft (Stammgast).
var combos_taken: Dictionary = {}
## Beleg des letzten Siegs (_win_stage), mit der nächsten Etappe leer.
var last_win: Dictionary = {}

# --- Der Topf ---
var pot := Pot.new()
## Je Etappe einmal: Bumerang.
var boomerang_used := false

## Immer genau POOL_SIZE Einträge, jeder eine EIGENE DieDefinition-Instanz,
## damit eine Ätzung nie mehrere Würfel zugleich verändert.
var owned_pool: Array[DieDefinition] = []
var owned_charms: Array[Charm] = []
## Versiegelte Pakete im Werkstatt-Lager; sie warten dort beliebig lange. Eine
## Aufwertung existiert nur SO oder angewendet - einen losen Vorrat gibt es nicht.
var owned_packs: Array[Pack] = []
## Laufende Paket-Nummer: _stash_pack stempelt sie beim Einlagern. An ihr hängen
## Lager-Platz, Vormerkung und Körper - Indizes brechen beim Umsortieren.
var pack_serial: int = 0
## Platzierte Nebenwetten (geparkt, SideBet.ENABLED).
var active_side_bets: Array[SideBet] = []
## Steckplätze je Kombinations-Reihe (ComboRows, Reihe -> Array aus ComboPart oder null, Länge =
## socket_count). Gelesen wird über parts_of, geschrieben nur hier.
var combo_parts: Dictionary = {}
## Gekaufte oder gewonnene Module, die noch ihren Steckplatz suchen (die Strecke bis
## zur Wahl, kein Lager).
var pending_parts: Array[ComboPart] = []

# Zustand der Effektkatalog-Charms:
## Fumbles des Laufs (sinkt nie), verlorene Hände der Etappe
## und ihre Stufe des Fumble-Preises (next_fumble_cost).
var farkle_count: int = 0
## Basispunkte, die gewertete Würfel in dieser Etappe schon brachten (Vollzähler am Meisterschritt).
var stage_dice_base := 0.0
var stage_fumbles: int = 0
var priced_fumbles: int = 0
## Verbrauchte Freiwürfe der Etappe.
var free_throws_used := 0
var lumpensammler_value: int = 0  # Glückszahl, je Etappe neu (0 = kein Lumpensammler)
var old_penny_payouts: int = 0  # Glücksgroschen: wächst erst NACH jeder Auszahlung
## Rampenlicht: die Kombinationen dieser Etappe, die noch im Licht stehen; kassiert fällt eine heraus.
var spotlight_combos: Array[String] = []
## Kristallkugel: Ansage der laufenden Hand ("" = keine). Urlader: Mult der ersten Hand dieser Etappe.
## Drehtür: Augen, die Würfel dieser Hand beim Neuwurf abgaben.
var called_combo := ""
var boot_mult := 0.0
var rerolled_eyes := 0
## Dauerhaftes Wachstum je Kombination (key -> Vector2i(Basispunkte, Mult)).
var combo_growth: Dictionary = {}

## Speicher der Phosphoreszenz je Würfel-Exemplar (Instanz-id des DieDefinition):
## Basispunkte, und unter der Leuchtstoffröhre auch der Mult. Beide SAMMELN über
## den ganzen Run - sie sterben erst mit dem Run, nicht mit der Etappe.
var essence_phosphor_store: Dictionary = {}
var essence_phosphor_mult: Dictionary = {}
## Zähler der Etappe je Block ({Block: {MARK_…: Zahl}}): sie wirken nur, wenn DERSELBE Block wieder spielt.
var _block_marks: Dictionary = {}
const MARK_HANDS := "hands"  # Mitternachtssonne
const MARK_FUMBLES := "fumbles"  # Vulkanblitz
const MARK_TRIGGERS := "triggers"  # Dunkelkammer
const MARK_CRITS := "crits"  # Gewitterfront
const MARK_BARE := "bare"  # Neonmarker: gewertete materiallose Würfel
## Fumbles des LAUFS, bei denen ein Vulkanblitz in der Grube lag. Immer mitgeführt; ob
## sie zählen, entscheidet allein die Aschewolke.
var ash_fumbles: int = 0

static func new_run(prestige: Prestige = null) -> GameRun:
	var run := GameRun.new()
	if prestige != null:
		run.start_set = prestige.start_set
		run.cost_step = prestige.step
		if Prestige.ENABLED:
			run.perks = prestige.levels.duplicate()
			run.paths = prestige.paths.duplicate()
			run.promised = prestige.promised.duplicate()
			run.opening_free_pack = run.perk(Upgrade.OPENING_PACK) > 0
	for i in POOL_SIZE:
		run.owned_pool.append(DieDefinition.standard())
	run.money = START_MONEY
	run._lay_start_set()
	run._roll_secret_stock()  # der Schwarzmarkt steht ab dem Eröffnungsladen offen
	return run

## Startsatz: Würfel des ersten Blocks, Geld und Projektoren; mit Prestige ist er ohne seine Aufwertung immer der normale.
func _lay_start_set() -> void:
	if (Prestige.ENABLED and perk(Upgrade.START_SET) <= 0) or not StartSet.CATALOG.has(start_set):
		start_set = StartSet.NORMAL
	var kit: Dictionary = StartSet.CATALOG[start_set]
	for die: DieDefinition in owned_pool.slice(0, BLOCK_SIZE):
		die.faces.assign(kit["faces"])
		for face in die.faces.size():
			if bool(kit["ruby"]) and die.faces[face] == 6:
				die.set_face_material(face, DieMaterial.RUBY)
	if int(kit["money"]) >= 0:
		money = int(kit["money"])
	projectors = clampi(START_PROJECTORS + perk(Upgrade.PROJECTOR) + int(kit["projectors"]), 1, MAX_PROJECTORS)

## Stufe einer Aufwertung in diesem Lauf (0 = keine).
func perk(id: String) -> int:
	return int(perks.get(id, 0))

## Wirkende Charm-ids für Wertungen: Totems (Papagei/Echo) liefern die id ihres
## Nachbarn statt der eigenen; ein Totem auf Totem/Leere bleibt wirkungslos.
## Ein ausgebauter Charm nennt seine Richtung (CharmWay), nicht sich selbst.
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
		var charm_id := owned_charms[i].effect_id()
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
	var neighbor_id := owned_charms[index].effect_id()
	if neighbor_id == Charm.PARROT_TOTEM or neighbor_id == Charm.ECHO_TOTEM:
		return ""  # Totems kopieren keine Totems
	return neighbor_id

## Jede Geld-Buchung des Laufs.
func add_money(amount: int) -> void:
	money += amount
	_check_wraparound()

# --- Kaufkraft: der EINE Weg jeder Kauf-Prüfung (Overflow hängt hier ein) ---

## Schuldenrahmen in Dollar (0 = keine Schulden erlaubt).
func credit_limit() -> int:
	return rig.credit_limit()

func can_afford(price: int) -> bool:
	return money - maxi(price, 0) >= -credit_limit()

func fumble_hint() -> String:
	var lines := fumble_readers()
	var head := "%d in dieser Etappe." % priced_fumbles
	if lines.is_empty():
		return head + " Noch liest nichts den Zähler."
	var nl := String.chr(10)
	return head + nl + nl.join(lines)

## --- Aus der Ladenstufe abgeleitete Leitern ----------------------------
## Alles läuft über diese Abfragen, damit Aufrufer nie rohe Stufen vergleichen.

## Halbierte Nachschub-Gebühr ab TIER_CHEAP_FLIP (stapelt mit dem Wechselgeld-Charm).
func shop_flip_fee_factor() -> float:
	return 0.5 if shop_tier() >= TIER_CHEAP_FLIP else 1.0

## Die Ladenstufe (Sonderposten, Nachschub-Gebühr) folgt den gewonnenen Etappen.
func shop_tier() -> int:
	return clampi(1 + SHOP_TIERS_PER_STAGE * stages_won, 1, TIER_MAX)

## Ob ein Paket-Platz belegt wird.
func shop_seat_offered(seat: int) -> bool:
	return seat >= 0 and seat < SHOP_PACK_PLACES

## Die Bahn (LANE_*) eines Paket-Platzes - fest, nie gewürfelt.
static func shop_pack_kind_for(seat: int) -> int:
	return SHOP_PACK_LANES[clampi(seat, 0, SHOP_PACK_LANES.size() - 1)]

## Anteil je Seltenheit für Ware des Ladens ab from: dieselben wie an der Chancentafel, was darunter liegt,
## verteilt sich anteilig.
func shop_odds(from: int = Pack.RARITY_COMMON) -> Dictionary:
	return Stage.odds_at(int(stage.bars[Stage.RARITY]["runs"]) if stage != null else 0, from)

func shop_charm_slots() -> int:
	return SHOP_CHARM_SLOTS + (0 if ExpansionRig.ENABLED else SHOP_PATCH_SEAT_CHARMS)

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
## aus Laden-Paketen nach so vielen vollen Balken rechts. Bucht nichts.
static func debug_cards(count: int, fulls: int,
		rng: RandomNumberGenerator = null) -> Array[Pack]:
	var out: Array[Pack] = []
	for sort in [CardPack.SORT_NUMBER, CardPack.SORT_MATERIAL]:
		for i in count:
			var pack := CardPack.roll_shop(sort, Stage.odds_at(fulls), rng)
			out.append(Pack.by_type(String(CardPack.SORT_TYPES[sort]), pack.rarity, rng))
	return out

## Kauft einen Charm - der Preis wird nur fällig, wenn der Dock ihn auch aufnimmt.
func purchase_charm(charm: Charm, price: int) -> bool:
	if charms_full() or not shop_open():
		return false
	# Nie teurer verkauft als gekauft, sonst druckt ein tiefer Rabatt Geld.
	charm.sell_value = mini(charm.sell_value, maxi(1, price))
	add_money(-price)
	return _grant_charm(charm)

## Was der TAUSCH gegen den Charm auf Platz index kostet: Preis minus dessen Verkaufswert
## (negativ = es kommt Geld heraus).
func charm_swap_cost(index: int, price: int) -> int:
	return price - charm_sell_value(index)

func can_swap_charm(index: int, price: int) -> bool:
	return shop_open() and index >= 0 and index < owned_charms.size() and owned_charms.size() <= charm_capacity() \
		and can_afford(charm_swap_cost(index, price))

## TAUSCH am vollen Dock: der alte Charm geht zum Verkaufswert, der neue kommt. Alles oder nichts;
## price ist der gezeigte Preis, auch wenn mit dem alten ein Rabatt geht.
func swap_charm(index: int, charm: Charm, price: int) -> bool:
	if charm == null or not can_swap_charm(index, price):
		return false
	sell_charm(index)
	return purchase_charm(charm, price)

# --- Ausbau im Laden (CharmWay, docs/plan_charm_ausbau_laden.md) ---

## Welche Richtungen in diesem Lauf auslagen und welche gekauft wurden; Prestige zählt sie über die Läufe.
var ways_seen: Array[String] = []
var ways_bought: Array[String] = []

func note_way_seen(way: String) -> void:
	if not ways_seen.has(way):
		ways_seen.append(way)

## Der Platz des eigenen, noch unausgebauten Charms, dem dieses Angebot gilt (-1 = es gilt nicht mehr).
func way_target(offer: Charm) -> int:
	if offer == null or offer.way == "":
		return -1
	for i in owned_charms.size():
		if owned_charms[i].id == offer.id and owned_charms[i].way == "":
			return i
	return -1

func can_install_way(offer: Charm, price: int) -> bool:
	return shop_open() and way_target(offer) >= 0 and can_afford(price)

## Kauft den Ausbau: die neue Diskette ersetzt die alte am selben Platz, auch am vollen Dock. Alles oder nichts; der Verkaufswert
## ist die Hälfte beider Preise, der Zustand des Exemplars bleibt.
func install_way(offer: Charm, price: int) -> bool:
	if not can_install_way(offer, price):
		return false
	var slot := way_target(offer)
	var old := owned_charms[slot]
	offer.sell_value = old.sell_value + mini(offer.sell_value, maxi(1, price))
	offer.spent_charges = old.spent_charges
	offer.switched_off = old.switched_off
	add_money(-price)
	owned_charms[slot] = offer
	ways_bought.append(offer.way)
	charms_changed.emit()
	return true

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
	return PROJECTOR_PRICE_STEP * (projectors_gained + 1)

func _add_projector() -> void:
	projectors += 1
	projectors_gained += 1
	projectors_changed.emit()
	charms_changed.emit()  # ein Platz ist frei geworden: Läden und Reihe ziehen nach

## Ein Projektor geht. Sein Platz muß schon leer sein: die Reihe der Charms schneidet sonst den letzten ab.
func _drop_projector() -> void:
	projectors -= 1
	projectors_changed.emit()
	charms_changed.emit()

## Einziger Einzug eines Charms - Laden wie Schwarzmarkt gehen hier durch, damit
## der Sonderfall Lumpensammler (Glückszahl sofort würfeln) nie auseinanderläuft.
## false = der Dock ist voll, der Charm ist NICHT eingezogen.
func _grant_charm(charm: Charm) -> bool:
	if charms_full():
		return false
	owned_charms.append(charm)
	usage.see(ItemPath.charm(charm.id))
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

## Kauft ein versiegeltes Paket; false = nichts gebucht.
func purchase_pack(pack: Pack, price: int) -> bool:
	if pack == null or not shop_open():
		return false
	add_money(-price)
	opening_free_pack = false
	grant_pack(pack)
	return true

## So viele Nachschübe je Besuch sind gratis.
func free_restocks() -> int:
	return 1 + perk(Upgrade.RESTOCK)

## Zusagen einer Art (ItemPath.CHARM usw.), die noch nicht auslagen.
func open_promises(kind: String) -> Array[String]:
	return promised.filter(func(key: String) -> bool:
		return ItemPath.kind_of(key) == kind and not promises_laid.has(key))

# --- Die PAKET-AUSWAHL -------------------------------------------------------------
# Ein Paket wird beim ÖFFNEN gewürfelt: Optionen und Zahl der Wahlen
# stehen ab da fest (Buchung vor dem Licht). Gebucht wird jede Wahl beim Bestätigen.

## Geöffnete Pakete, die noch auf ihre Wahl warten - eines nach dem anderen.
var pending_pack_choices: Array[PackChoice] = []
## Neu mischen kostet so viel ⚡.
const PACK_RESHUFFLE_ENERGY := 1
## Kauft ein KARTEN-PAKET (auch das Essenz-Paket): zahlen, sofort
## ÖFFNEN. null = nichts gebucht.
func purchase_card_pack(card_pack: CardPack, price: int,
		rng: RandomNumberGenerator = null) -> PackChoice:
	if not shop_open():
		return null
	return _purchase_open(card_pack, price, rng)

func _purchase_open(pack: Resource, price: int, rng: RandomNumberGenerator) -> PackChoice:
	if pack == null:
		return null
	add_money(-price)
	opening_free_pack = false
	return _open_pack(pack.duplicate(), rng)

## Kauft ein MODUL-PAKET: zahlen, drei Module würfeln - ALLE fallen nach pending_parts -,
## und genau eines darf EINGEBAUT werden (module_keeps; der Rest verfällt mit dem Beutel).
## Leer = nichts gekauft.
func purchase_module_pack(module_pack: ModulePack, price: int,
		rng: RandomNumberGenerator = null) -> Array[ComboPart]:
	var out: Array[ComboPart] = []
	if module_pack == null or not shop_open():
		return out
	add_money(-price)
	opening_free_pack = false
	for part in ModulePack.roll_contents(module_pack, PackChoice.OPTIONS, rng, paths):
		stash_part(part, true)
		out.append(pending_parts[pending_parts.size() - 1])
	module_keeps += mini(PackChoice.PICKS, out.size())
	return out

## Wie viele Paket-Module noch EINGEBAUT werden dürfen (die Würfe aller offenen Beutel).
var module_keeps := 0
## Was der letzte Einbau verfallen ließ (der Wurf ist aufgebraucht) - für die Zeremonie.
var last_lapsed_parts: Array[ComboPart] = []

# --- Die PAKET-ARTEN ---------------------------------------------------------------

const LANE_NUMBERS := 0
const LANE_EXTRA := 1
const LANE_SOULS := 2
const LANE_MODULES := 3
## Die festen Bahnen der Paket-Plätze, von links: Zahlen, Material oder Sonder, Essenzen, Module.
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

## Öffnet ein Paket in die Warteschlange der Auswahl.
func _open_pack(pack: Resource, rng: RandomNumberGenerator) -> PackChoice:
	var choice := PackChoice.new()
	choice.pack = pack
	choice.options = _roll_pack_options(pack, rng)
	choice.picks = mini(PackChoice.PICKS, choice.options.size())
	return _queue_opened(choice)

func _queue_opened(choice: PackChoice) -> PackChoice:
	pending_pack_choices.append(choice)
	return choice

## Die Optionen eines KARTEN-Pakets nach seiner Sorte. Essenz-Pakete würfelt DiceOffer:
## ohne Unikat im Besitz.
func _roll_pack_options(pack: Resource, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	if not (pack is CardPack):
		return out
	var card_pack := pack as CardPack
	if card_pack.is_soul():
		out.append_array(DiceOffer.roll_soul_cards(card_pack, owned_essence_ids(), rng, paths))
	else:
		out.append_array(CardPack.roll_contents(card_pack, rng))
	for card: Pack in out:
		lift_pack(card, rng)
	return out

## Die Auswahl, die gerade dran ist (null = keine).
func current_pack_choice() -> PackChoice:
	return pending_pack_choices[0] if not pending_pack_choices.is_empty() else null

## Was Neu mischen gerade kostet (-1 = nicht mehr erlaubt).
func pack_reshuffle_cost(choice: PackChoice) -> int:
	if choice == null or choice.rerolled:
		return -1
	return PACK_RESHUFFLE_ENERGY

func can_reshuffle_pack(choice: PackChoice) -> bool:
	var cost := pack_reshuffle_cost(choice)
	return cost >= 0 and energy >= cost

## NEU MISCHEN: Karten-Pakete tauschen die Optionen (Zahl und Wahlen bleiben).
func reshuffle_pack_choice(choice: PackChoice, rng: RandomNumberGenerator = null) -> bool:
	if not can_reshuffle_pack(choice) or not pending_pack_choices.has(choice):
		return false
	var cost := pack_reshuffle_cost(choice)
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
## einmal meldet.
func _stash_pack(pack: Pack, sorted := true) -> Pack:
	lift_pack(pack)
	pack_serial += 1
	pack.pack_uid = pack_serial
	owned_packs.append(pack)
	if sorted:
		_sort_packs()
	return pack

## Legt die Stempel-Aufwertungen des Laufs auf eine Karte, je Karte einmal. Wo eine Karte GEZEIGT wird, bevor sie ins Lager
## geht, steht der Aufruf schon dort: das gezeigte Stück ist das gebuchte.
func lift_pack(pack: Pack, rng: RandomNumberGenerator = null) -> Pack:
	return pack.lift(perks, paths, rng) if pack != null else null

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

## uid -> Index in owned_packs; ein überholter Eintrag fällt beim Lesen auf und baut neu.
var _pack_index := {}

func pack_index_of(uid: int) -> int:
	if uid <= 0:
		return -1
	var index := int(_pack_index.get(uid, -1))
	if index >= 0 and index < owned_packs.size() and owned_packs[index].pack_uid == uid:
		return index
	_pack_index.clear()
	for i in owned_packs.size():
		_pack_index[owned_packs[i].pack_uid] = i
	return int(_pack_index.get(uid, -1))

## Räumt das Lager auf: das Beste jeder Sorte steht vorn (_type_key), dann die uid.
func tidy_packs() -> void:
	if owned_packs.size() < 2:
		return
	_sort_packs()
	packs_changed.emit()

## Die uid schließt den Schlüssel, weil sort_custom nicht stabil ist.
func _sort_packs() -> void:
	var keys := {}
	for pack in owned_packs:
		keys[pack] = _type_key(pack) + [pack.pack_uid]
	owned_packs.sort_custom(func(a: Pack, b: Pack) -> bool: return keys[a] < keys[b])

## Der RANG eines Pakets: Sorte, dann absteigend Seltenheit, Ladungen und Stärke, dann Inhalt und Material.
func _type_key(pack: Pack) -> Array:
	var content := pack.type
	if pack.targets_die():
		content = pack.essence_id
	elif pack.is_catalyst():
		content = pack.catalyst_id
	elif pack.is_operator():
		content = pack.operator_id
	elif pack.fixed_engraving != null:
		content = pack.fixed_engraving.id
	return [Pack.shelf_rank(pack), -pack.rarity, -pack.charges, -pack.strength(), content, pack.material_id()]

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

## --- Prägungen je Werkstatt-Besuch -------------------------------------------------
## Jeder Block nimmt EINE Prägung je Besuch, mit dem Zweiten Druck einer davon zwei; hier steht je Prägung ihr Block, die nächste
## Etappe leert die Liste. Die Erdungsklemme prägt, ohne zu zählen, auch einen schon geprägten Block.
var pressed_blocks: Array[int] = []

func block_pressable(k: int) -> bool:
	return shop_open() and k >= 0 and k < block_count() and not retired_blocks.has(k) \
		and (not pressed_blocks.has(k) or second_press_open())

## Zweiter Druck: in diesem Besuch wurde noch kein Block zweimal geprägt.
func second_press_open() -> bool:
	return perk(Upgrade.SECOND_PRESS) > 0 and pressed_blocks.all(func(k: int) -> bool: return pressed_blocks.count(k) == 1)

## Prägungen, die in diesem Besuch noch frei sind: je ungeprägtem Block eine, dazu der Zweite Druck.
func presses_left() -> int:
	var free := range(block_count()).filter(block_pressable)
	var fresh := free.filter(func(k: int) -> bool: return not pressed_blocks.has(k)).size()
	return fresh + int(second_press_open() and not free.is_empty())

func press_allowed() -> bool:
	return presses_left() > 0

# --- Die PRÄGUNG mit KARTEN-STEMPELN ---------------------------------------------------
# Ein PLAN ist ein Array von Einträgen {uid, seat, col, row, cell, turns, die, block}: seat BOARD =
# genau aufs Brett (col = Spalte, row = Seite), CLAMP = ein Katalysator, SOUL = eine Essenz-Karte
# auf den Würfel die (Pool-Index) des Bretts block. Die Reihenfolge im Array ist die Folge
# innerhalb einer Sitz-Art; ohne seat sitzt eine Essenz auf SOUL, ein Katalysator auf CLAMP, sonst
# Brett. Ein Brett-Eintrag gilt jedem Bank-Block (BENCH_BLOCKS) an derselben Lage. discharge = true entlädt die
# ganze Prägung (Taste ENTLADEN, nur mit dem Entlader).

const PRESS_SEAT_BOARD := "board"
const PRESS_SEAT_CLAMP := "clamp"
const PRESS_SEAT_SOUL := "soul"
## Die vier Plätze je Prägung: Zahlen, Material, Essenzen, Joker (slots_fit).
const PRESS_READERS := 4
const PRESS_PRECISE := "precise"
const PRESS_BLIND := "blind"
## So viele Blöcke liegen zugleich auf der Bank.
const BENCH_BLOCKS := 1
## Der Block auf der Bank: der Spieler wählt ihn (choose_bench_block), er bleibt über Etappen stehen.
var bench_block := 0

## Plan-Fehler der Essenz-Karte.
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

## Überspannung: dieser Block setzt die laufende Etappe aus (-1 = keiner); gesetzt beim Entladen
## als sit_out_next, scharf ab dem nächsten Etappenbeginn: er hat dann keine Einsätze.
var sit_out_block := -1
var sit_out_next := -1

## Der Block, der diese Etappe aussetzt (-1 = keiner).
func sitting_out_block() -> int:
	return sit_out_block if sit_out_block >= 0 and sit_out_block < block_count() else -1

## Die Würfel des ausgesetzten Blocks (leer = keiner).
func sitting_out_dice() -> Array[DieDefinition]:
	var b := sitting_out_block()
	return block_dice(b) if b >= 0 else [] as Array[DieDefinition]

## Die Zulage jeder Karten-Stempelung: der Lötkolben.
func card_stamp_terms() -> Dictionary:
	return {"pointer_add": charm_ids().has(Charm.SOLDERING_IRON)}

## Der Block auf der Bank (bench_block, auf die Blockzahl geklemmt); an die Stelle eines hergegebenen tritt der nächste.
func bench_blocks() -> Array[int]:
	var out: Array[int] = []
	var count := block_count()
	var first := clampi(bench_block, 0, maxi(0, count - 1))
	for n in count:
		var k := (first + n) % count
		if not retired_blocks.has(k) and out.size() < BENCH_BLOCKS:
			out.append(k)
	return out

## Legt Block k auf die Bank, solange der Laden offen ist, auch einen schon geprägten, nie einen hergegebenen. Der
## Aufrufer verwirft den ungebuchten Plan, er gehört zum alten Block.
func choose_bench_block(k: int) -> bool:
	if not shop_open() or k < 0 or k >= block_count() or retired_blocks.has(k):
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

## Der Fehler EINES Eintrags ("" = er taugt), ohne Prüfung der übrigen Prägungen und Überlappung.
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

## Die Art eines Stempels: Zahl, Material, Essenz oder Sonder (Pack.SHELF_ORDER).
static func press_sort(pack: Pack) -> String:
	return Pack.shelf_of(pack)

## Passen diese Stempel in die vier Plätze? Zahl, Material und Essenz haben je einen eigenen; was keinen findet, braucht
## den EINEN Joker, der Sonderbestand immer.
static func slots_fit(packs: Array) -> bool:
	var counts := {}
	for pack: Pack in packs:
		if pack != null:
			counts[press_sort(pack)] = int(counts.get(press_sort(pack), 0)) + 1
	var homeless := 0
	for sort: String in counts:
		homeless += int(counts[sort]) - (0 if sort == Pack.SHELF_SPECIAL else 1)
	return homeless <= 1

## Ist dieser Plan jetzt prägbar? "" = ja, sonst ein Grund-Schlüssel.
func press_plan_error(plan: Array, discharge := false) -> String:
	var bench := _bench_indices()
	if bench.is_empty():
		return "row"
	if not shop_open():
		return "closed"
	if discharge and not rig.discharge_allowed():
		return "no_discharge"
	var entries := _press_entries(plan)
	if entries.is_empty():
		return "empty"
	if not slots_fit(entries.map(func(entry: Dictionary) -> Pack: return entry["pack"])):
		return "slots"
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
	if not grounded and not bench_blocks().all(block_pressable):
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
## seinen Essenzen; ungültige Einträge fallen aus. {boards: [dice je Brett], rows, steps}; steps wie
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
			if _press_entry_error(entry, bench) != "":
				continue
			for n in press_strikes(entry["pack"]):
				steps.append(_stamp_step(boards[board], block, board, shot,
					(entry["pack"] as Pack).stamp, entry, PRESS_PRECISE, terms))
				shot += 1
		for entry in _seated(entries, PRESS_SEAT_SOUL):
			if int(entry["block"]) == board and _press_entry_error(entry, bench) == "":
				var at := block.find(int(entry["die"]))
				steps.append(_soul_step((boards[board] as Array)[at], entry["pack"], entry, board, shot, false))
				shot += 1
	return {"boards": boards, "rows": bench_blocks(), "steps": steps}

## So oft prägt eine Ladung dieses Stempels: die letzte mit der Blitzlichtbirne doppelt.
func press_strikes(pack: Pack) -> int:
	return 1 + charm_ids().count(Charm.FLASHBULB) if pack != null and pack.charges == 1 else 1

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

## Eine Essenz-Prägung samt Bericht: die neue Essenz, die alte ist verloren. book = auf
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

## Leert den Laufzustand einer Essenz an diesem Würfel (Phosphor-Speicher).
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
## den Stand der vorigen), dann die Essenzen. Jeder Stempel und jede Essenz kostet 1 Ladung (press_strikes
## Schläge); eine leere Essenz rettet auch die Zwinge nicht. discharge: jeder Stempel gibt alle Ladungen als discharge_shots zufällige Lagen (Brett −1 =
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
			for n in press_strikes(pack):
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
			burned.append(pack.pack_uid)  # die Zwinge rettet keine Essenz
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
	_sort_packs()  # die Ladungen sind gesunken
	if not grounded:
		pressed_blocks.append_array(bench_rows)
	packs_changed.emit()
	press_changed.emit()
	note_pool_changed()
	return {"steps": steps, "free": grounded, "burned": burned, "kept": kept, "residual": residual,
		"energy": paid, "money": recovered, "sit_out": sit_out_next if discharge and rig.overvoltage() else -1}

# --- VERSCHMELZEN (Plan docs/plan_werkstatt_register.md) --------------------------------------
# Je drei Stempel derselben Sorte und Seltenheit werden EIN zufälliger der nächsten, in Kette bis unter den Halt.

const MERGE_COUNT := 3
const MERGE_SORTS: Array[String] = [Engraving.CATEGORY_NUMBER, Engraving.CATEGORY_MATERIAL, Pack.SHELF_ESSENCE]
const MERGE_OFF := -1
## Legendär bleibt Fund.
const MERGE_STOPS: Array[int] = [Pack.RARITY_UNCOMMON, Pack.RARITY_RARE, Pack.RARITY_EPIC]
## Der HALT je Sorte: diese Seltenheit entsteht noch, verbraucht wird nur, was darunter liegt.
var merge_stop := {Engraving.CATEGORY_NUMBER: Pack.RARITY_EPIC, Engraving.CATEGORY_MATERIAL: Pack.RARITY_RARE,
	Pack.SHELF_ESSENCE: MERGE_OFF}

func merge_stop_of(sort: String) -> int:
	return int(merge_stop.get(sort, MERGE_OFF))

## Setzt den Halt einer Sorte; derselbe noch einmal schaltet sie aus. false = nichts geändert.
func toggle_merge_stop(sort: String, rarity: int) -> bool:
	if not MERGE_SORTS.has(sort) or not MERGE_STOPS.has(rarity):
		return false
	merge_stop[sort] = MERGE_OFF if merge_stop_of(sort) == rarity else rarity
	return true

## BEHALTEN an oder aus: ein behaltener Stempel wird nie verschmolzen.
func toggle_kept(uid: int) -> bool:
	var pack := pack_by_uid(uid)
	if pack == null:
		return false
	pack.kept = not pack.kept
	return true

## Was VERSCHMELZEN täte, ohne zu würfeln: {groups: [{sort, rarity, uids, made (verbrauchte Zwischenstücke), merges}],
## before, after (Stempel je Seltenheit), charges_before, charges_after, merges, kept, off, left}; left nennt je
## Sorte, was fertig übrig bleibt: {sort: [Anzahl je Seltenheit]}.
func merge_plan(sorts: Array[String], excluded: Array[int] = []) -> Dictionary:
	var out := {"groups": [] as Array[Dictionary], "before": [0, 0, 0, 0, 0], "after": [0, 0, 0, 0, 0],
		"charges_before": 0, "charges_after": 0, "merges": 0, "kept": 0, "off": [] as Array[String], "left": {}}
	for sort in sorts:
		_plan_sort(sort, excluded, out)
	return out

func _plan_sort(sort: String, excluded: Array[int], out: Dictionary) -> void:
	var stop := merge_stop_of(sort)
	if stop == MERGE_OFF:
		(out["off"] as Array[String]).append(sort)
	var free: Array = [[], [], [], [], []]
	for pack in owned_packs:
		if press_sort(pack) != sort:
			continue
		out["before"][pack.rarity] += 1
		out["after"][pack.rarity] += 1
		out["charges_before"] += pack.charges
		out["charges_after"] += pack.charges
		if pack.rarity >= stop:
			continue
		if pack.kept:
			out["kept"] += 1
		elif not excluded.has(pack.pack_uid):
			(free[pack.rarity] as Array).append(pack)
	# Zwischenstücke gehen zuerst: sie sind gewürfelt, die eigenen hat der Spieler gesehen.
	var made: Array[int] = [0, 0, 0, 0, 0]
	for rarity in range(0, stop):
		var packs: Array = free[rarity]
		var merges := (packs.size() + made[rarity]) / MERGE_COUNT
		if merges < 1 or not _can_make(sort, rarity + 1):
			continue
		packs.sort_custom(func(a: Pack, b: Pack) -> bool:
			return [a.strength(), a.charges, a.pack_uid] < [b.strength(), b.charges, b.pack_uid])
		var from_made := mini(made[rarity], merges * MERGE_COUNT)
		var uids: Array[int] = []
		for pack: Pack in packs.slice(0, merges * MERGE_COUNT - from_made):
			uids.append(pack.pack_uid)
			out["charges_after"] -= pack.charges
		made[rarity] -= from_made
		made[rarity + 1] += merges
		out["after"][rarity] -= merges * MERGE_COUNT
		out["after"][rarity + 1] += merges
		out["charges_after"] += merges - from_made
		out["merges"] += merges
		(out["groups"] as Array[Dictionary]).append({"sort": sort, "rarity": rarity, "uids": uids, "made": from_made, "merges": merges})
	out["left"][sort] = made

## Gibt es in dieser Sorte und Seltenheit überhaupt etwas zu würfeln?
func _can_make(sort: String, rarity: int) -> bool:
	return sort != Pack.SHELF_ESSENCE or DiceOffer.roll_tradeable_soul(owned_essence_ids(), rarity, null, paths) != ""

## Verschmilzt alles unter dem Halt dieser Sorten: {victims (Pack), results (Pack), merges}; {} = nichts gebucht.
## excluded: uids im Leser, in der Hand oder im Flug.
func merge_all(sorts: Array[String], excluded: Array[int] = [], rng: RandomNumberGenerator = null) -> Dictionary:
	if not shop_open():
		return {}
	var plan := merge_plan(sorts, excluded)
	if int(plan["merges"]) < 1:
		return {}
	var gone := {}
	for group: Dictionary in plan["groups"]:
		for uid: int in group["uids"]:
			gone[uid] = true
	var victims: Array[Pack] = []
	victims.assign(owned_packs.filter(func(pack: Pack) -> bool: return gone.has(pack.pack_uid)))
	owned_packs.assign(owned_packs.filter(func(pack: Pack) -> bool: return not gone.has(pack.pack_uid)))
	var results: Array[Pack] = []
	for sort: String in plan["left"]:
		for rarity in Pack.RARITIES:
			for n in int(plan["left"][sort][rarity]):
				results.append(_stash_pack(_merge_result(sort, rarity, rng), false))
	_sort_packs()
	packs_changed.emit()
	return {"victims": victims, "results": results, "merges": plan["merges"]}

func _merge_result(sort: String, rarity: int, rng: RandomNumberGenerator) -> Pack:
	if sort == Pack.SHELF_ESSENCE:
		return lift_pack(Pack.essence_card(DiceOffer.roll_tradeable_soul(owned_essence_ids(), rarity, rng, paths)), rng)
	var result := lift_pack(Pack.number_pack(rng, rarity) if sort == Engraving.CATEGORY_NUMBER else Pack.material_pack(rng, rarity), rng)
	# EINE Ladung: sonst gäben drei fast leere Stempel mehr Prägungen zurück, als sie kosten.
	result.charges_max = 1
	result.charges = 1
	return result

# --- Steckplätze: Module in den Kombinations-Reihen --------------------------

## Steckplätze einer Reihe (ComboRows.SLOTS_PER_ROW), alle von Anfang an offen.
func socket_count(row: int) -> int:
	return ComboRows.slots_of(row)

## Belegung einer Reihe, auf socket_count aufgefüllt (null = frei). NUR lesen -
## geschrieben wird über install_pending_part/move_part.
func parts_of(row: int) -> Array:
	if not ComboRows.is_row(row):
		return []
	var fitted := _fit_sockets(combo_parts.get(row, []), socket_count(row))
	combo_parts[row] = fitted
	return fitted

## Freie Steckplätze über alle Reihen.
func free_socket_count() -> int:
	return int(ComboRows.room_of(combo_parts)["free"])

## Der Platz für weitere Module (ComboRows.room_of); die wartenden haben ihren schon belegt.
func part_room() -> Dictionary:
	var room := ComboRows.room_of(combo_parts)
	for part in pending_parts:
		ComboRows.claim(room, part)
	return room

## Hat dieses Modul noch einen freien Platz oder einen Zwilling zum Verschmelzen?
func can_place(part: ComboPart) -> bool:
	return ComboRows.fits(part_room(), part)

## Was das Modul auf diesem Platz ergäbe, wenn es dort verschmilzt (null = kein Zwilling). Reine Auskunft.
func merge_result(part: ComboPart, row: int, slot: int) -> ComboPart:
	if part == null or not _valid_socket(row, slot):
		return null
	var there: ComboPart = parts_of(row)[slot]
	return there.merged(part) if part.merges_with(there) else null

## Alle Plätze, auf denen dieses Modul verschmelzen würde (x = Reihe, y = Platz).
func merge_targets(part: ComboPart) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for row in ComboRows.ROWS:
		for slot in socket_count(row):
			if merge_result(part, row, slot) != null:
				out.append(Vector2i(row, slot))
	return out

## Die Belegung, mit der gewertet wird: samt den Gästen aus der Nachbarreihe, hinter den echten Steckplätzen.
func scoring_parts() -> Dictionary:
	return ComboPartEffects.with_guests(combo_parts, paths)

## Wo das Modul eines Wertungs-Platzes wirklich steckt: Vector2i(Reihe, Steckplatz), slot -1 = nirgends mehr.
func socket_home(row: int, slot: int) -> Vector2i:
	var guest := slot - ComboRows.SLOTS_PER_ROW
	if guest < 0:
		return Vector2i(row, slot)
	var homes := ComboPartEffects.guest_homes(combo_parts, row, paths)
	return homes[guest] if guest < homes.size() else Vector2i(row, -1)

## Wirkt ein Anlasser in der nächsten Hand?
func starter_fires() -> bool:
	return DiceScoring.starter_fires({DiceScoring.CTX_FIRST_HAND: first_hand(), DiceScoring.CTX_BLOCK_HANDS: block_mark(MARK_HANDS),
		DiceScoring.CTX_PATHS: paths})

## Mißt eine gewertete Hand (UsageMeter), nach ihrer Schrittliste und vor book_combo_scored; ändert nur usage.
func measure_hand(key: String, values: Array[int], materials: Array[String], ctx: Dictionary, total: float,
		into: UsageMeter = null) -> void:
	if not Prestige.ENABLED:
		return  # gemessen wird nur für die Wahlen nach dem Lauf
	for id in owned_charm_ids():
		usage.see(ItemPath.charm(id))
	for row: int in combo_parts:
		for part: ComboPart in combo_parts[row]:
			if part != null:
				usage.see(ItemPath.part(part.id))
	for def in owned_pool:
		if def != null and def.essence_id != "":
			usage.see(ItemPath.essence(def.essence_id))
	(into if into != null else usage).measure(key, values, charm_ids(), materials, scoring_parts(), ctx, total)

## Merkt, was ein Charm zahlte, dessen Meisterschritt danach fragt.
func note_path_paid(charm_id: String, amount: int) -> void:
	if charm_id == Charm.STREET_MUSICIAN or charm_id == Charm.INTEREST_PENNY:
		path_paid[charm_id] = int(path_paid.get(charm_id, 0)) + amount

## Ein echter Fumble scharft jeden gesteckten Nachbrenner (counter 1 = scharf).
func _arm_afterburners() -> void:
	for row: int in combo_parts:
		for part in combo_parts[row]:
			if part != null and part.id == ComboPart.AFTERBURNER and part.counter == 0:
				part.counter = 1
				combo_parts_changed.emit(row)

## Was den Fumble-Zähler gerade liest, je Zeile "Name: Wirkung" - für den Hub-Hinweis.
func fumble_readers() -> Array[String]:
	var lines: Array[String] = []
	var ids := charm_ids()
	if ids.has(Charm.BROKEN_MIRROR) and farkle_count > 0:
		lines.append("Zerbrochener Spiegel: %s Mult" % CharmEffects.mirror_mark(farkle_count, paths, ids.count(Charm.BROKEN_MIRROR)))
	var cat := CharmEffects.black_cat_discount(farkle_count, ids, paths)
	if cat > 0.0:
		lines.append("Schwarze Katze: %s −%d%%" % ["Preise in Laden und Schwarzmarkt"
			if CharmEffects.black_cat_secret_discount(farkle_count, ids, paths) > 0.0 else "Ladenpreise", roundi(cat * 100.0)])
	return lines

## Ladenpreis eines Modul-Pakets in $ (Schnäppchenjäger, dann der Ladenfaktor).
func module_pack_shop_price(module_pack: ModulePack) -> int:
	var ids := charm_ids()
	return shop_price(CharmEffects.pack_price(module_pack.price, "", ids))

## Bucht ein Modul in pending_parts - als EIGENE Instanz (Zählwerk-Zustand).
## from_pack = aus einem Modul-Paket: sein Einbau darf ein steckendes VERDRÄNGEN.
## from_pot = aus dem Topf: liegt in der Grube, verdrängt nie, wird nie verworfen.
## from_secret_full = bei vollem Brett im Schwarzmarkt gekauft: verdrängt wie ein Paket-Modul.
func stash_part(part: ComboPart, from_pack := false, from_pot := false, from_secret_full := false) -> ComboPart:
	var own := part.instantiate()
	own.from_pack = from_pack
	own.from_pot = from_pot and not from_pack
	own.from_secret_full = from_secret_full
	pending_parts.append(own)
	usage.see(ItemPath.part(own.id))
	pending_parts_changed.emit()
	return own

## Was der Einbau des nächsten Teils auf diesem Platz verdrängt (null = nichts, auch beim
## Verschmelzen) - und ob es dabei VERLOREN geht (Paket, Schwarzmarkt bei vollem Brett).
func install_displaces(row: int, slot: int, pending_index := 0) -> ComboPart:
	if pending_index < 0 or pending_index >= pending_parts.size() \
			or not _valid_socket(row, slot) \
			or merge_result(pending_parts[pending_index], row, slot) != null:
		return null
	return parts_of(row)[slot]

func install_loses_displaced(pending_index := 0) -> bool:
	return pending_index >= 0 and pending_index < pending_parts.size() \
		and (pending_parts[pending_index].from_pack or pending_parts[pending_index].from_secret_full)

## Baut das nächste wartende Teil ein (Wett- und Rampenlicht-Module gehen der Reihe nach).
func install_pending_part(row: int, slot: int) -> bool:
	return install_pending_part_at(0, row, slot)

## Baut das wartende Teil pending_index in row/slot ein. Auf seinem Zwilling verschmilzt es;
## ein anderes tauscht: das alte Teil wird zum nächsten offenen Einbau - kommt das neue aus
## einem Modul-Paket (oder bei vollem Brett aus dem Schwarzmarkt), ist das alte VERLOREN.
func install_pending_part_at(pending_index: int, row: int, slot: int) -> bool:
	if pending_index < 0 or pending_index >= pending_parts.size() \
			or not _valid_socket(row, slot):
		return false
	var part := pending_parts[pending_index]
	var displaced := install_displaces(row, slot, pending_index)
	var loses := install_loses_displaced(pending_index)
	var merged := merge_result(part, row, slot)
	var sockets := parts_of(row).duplicate()
	sockets[slot] = merged if merged != null else part
	combo_parts[row] = sockets
	var from_pack := part.from_pack
	part.from_pack = false
	part.from_pot = false
	part.from_secret_full = false
	pending_parts.remove_at(pending_index)
	if displaced != null and not loses:
		pending_parts.insert(0, displaced)
	last_lapsed_parts.clear()
	# Nur ein Wurf zählt herunter (direkt gestashte Paket-Module kennen keinen).
	if from_pack and module_keeps > 0:
		module_keeps -= 1
		if module_keeps == 0:
			_lapse_pack_parts()
	_settle_module_keeps()
	pending_parts_changed.emit()
	combo_parts_changed.emit(row)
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

## Der erste freie Steckplatz einer Reihe (-1 = keiner).
func first_free_socket(row: int) -> int:
	return parts_of(row).find(null)

## Wohin ein Tipp beim EINBAU steckt (-1 = nirgends): ein freier Platz immer, ein
## belegter nur im Bearbeitungs-Fenster (sonst wäre Tausch wie Verschmelzen ein Umstecken
## mitten in der Etappe); slot -1 = die Reihe selbst, also ihr erster freier.
func install_target(row: int, slot: int, editable: bool) -> int:
	if not ComboRows.is_row(row):
		return -1
	if slot < 0:
		return first_free_socket(row)
	if not _valid_socket(row, slot):
		return -1
	if parts_of(row)[slot] == null or editable:
		return slot
	return -1

## Kann ein wartendes Teil jetzt überhaupt stecken? Ohne freien Platz nur per
## Tausch oder Verschmelzen, und beides braucht das Bearbeitungs-Fenster.
func can_install_pending(editable: bool) -> bool:
	if pending_parts.is_empty():
		return false
	return free_socket_count() > 0 or editable

## Steckt ein Teil um: auf seinem Zwilling verschmilzt es am ZIEL, ein anderes Ziel tauscht.
## editable = das Bearbeitungs-Fenster des Aufrufers (Laden, vor dem ersten Wurf) - zu, dann bleibt alles.
func move_part(from_row: int, from_slot: int, to_row: int, to_slot: int, editable: bool = true) -> bool:
	if not editable or not _valid_socket(from_row, from_slot) or not _valid_socket(to_row, to_slot):
		return false
	if from_row == to_row and from_slot == to_slot:
		return false
	var part: ComboPart = parts_of(from_row)[from_slot]
	if part == null:
		return false
	var merged := merge_result(part, to_row, to_slot)
	var from_sockets := parts_of(from_row).duplicate()
	var to_sockets := from_sockets if from_row == to_row else parts_of(to_row).duplicate()
	from_sockets[from_slot] = to_sockets[to_slot] if merged == null else null
	to_sockets[to_slot] = part if merged == null else merged
	combo_parts[from_row] = from_sockets
	combo_parts[to_row] = to_sockets
	if from_row != to_row:
		combo_parts_changed.emit(to_row)
	combo_parts_changed.emit(from_row)
	return true

## Die Wirk-Liste der Reihe - das, womit die Würfel der Hand zünden.
func scoring_chip(combo_key: String) -> Array:
	return ComboPartEffects.merged_chip(ComboPartEffects.chip(scoring_parts(), combo_key),
		ComboRows.tier_of(ComboRows.row_of(combo_key)), energy)

## So oft löst eine Kombination samt Modulen je Hand aus (Dreifacher Boden am Meisterschritt).
func combo_rounds() -> int:
	return 1 + CharmEffects.combo_repeats(charm_ids(), paths)

## Die Kombination wurde gewertet: Zählwerke und Schwingkreise wachsen, Münzprüfer zahlen.
## Gebucht beim Nehmen, VOR der Zeremonie. Liefert das gezahlte Geld.
func book_combo_scored(combo_key: String) -> int:
	var rounds := combo_rounds()
	var row := ComboRows.row_of(combo_key)
	var tier := ComboRows.tier_of(row)
	var sockets := ComboPartEffects.row_sockets(scoring_parts(), row)
	var grew := false
	for part: ComboPart in sockets:
		if part == null:
			continue
		var growth := ComboPartEffects.growth_of(part, tier)
		if growth > 0:
			part.counter += growth * ComboPartEffects.weight(sockets, part) * rounds  # die Kopplung zählt mit
			grew = true
		elif part.id == ComboPart.AFTERBURNER and part.counter > 0:
			part.counter = 0  # der Nachbrenner hat gezündet
			grew = true
	if grew:
		combo_parts_changed.emit(row)
	var money_gain := ComboPartEffects.scoring_money(sockets, tier) * rounds
	if money_gain > 0:
		add_money(money_gain)
	return money_gain

## Stromabnehmer: Energie je Wertung; was über den Deckel läuft, verfällt.
## Liefert, was wirklich im Speicher ankam - so viele Lichter fliegen.
func book_part_energy(combo_key: String) -> int:
	return book_copper_energy(ComboPartEffects.scoring_energy(scoring_chip(combo_key)) * combo_rounds())

func _valid_socket(row: int, slot: int) -> bool:
	return slot >= 0 and slot < socket_count(row)

## Bringt eine Belegung auf ihre Plätze: auffüllen mit null, was darüber liegt, rückt
## in freie Plätze davor.
func _fit_sockets(sockets: Array, count: int) -> Array:
	var out := sockets.duplicate()
	while out.size() < count:
		out.append(null)
	while out.size() > count:
		var tail = out.pop_back()
		var free := out.find(null)
		if tail != null and free >= 0:
			out[free] = tail
	return out

# --- Die Etappe: Beginn, Hand, Zuteilung, Ende ---------------------------------------
# Folge je Hand: choose_block → Würfe (note_throw öffnet die Hand) → der Spieler wählt den Balken → book_hand als
# LETZTE Buchung des Nehmens.

func stage_running() -> bool:
	return stage != null and stage.is_running()

## Ist das die Mitte in der laufenden Ziel-Etappe?
func at_goal(bar: int) -> bool:
	return stage_running() and stage.at_goal(bar)

## Laden, Schwarzmarkt und Werkstatt: offen nur zwischen den Etappen.
func shop_open() -> bool:
	return stage == null or (stage.phase == Stage.Phase.WON and not run_won())

## Das letzte Viertel ist geschafft: der Lauf ist zu Ende, danach bucht nichts mehr.
func run_won() -> bool:
	return stage != null and stage.phase == Stage.Phase.WON and quarter_levels.size() >= Stage.QUARTERS

func run_lost() -> bool:
	return stage != null and stage.phase == Stage.Phase.LOST

# --- Ziele ---

## Das Viertel, das läuft oder als nächstes beginnt.
func current_quarter() -> int:
	return mini(quarter_levels.size() + 1, Stage.QUARTERS)

## Level des Laufs, bei dem Viertel quarter begann.
func quarter_base(quarter: int) -> int:
	var sum := 0
	for n in mini(quarter - 1, quarter_levels.size()):
		sum += quarter_levels[n]
	return sum

func run_level() -> int:
	return stage.run_level() if stage != null else 0

## Level, die der ganze Lauf verlangt; geprüft wird es erst mit dem letzten Viertel.
func run_goal() -> int:
	return Stage.RUN_GOAL + run_goal_shift

## Level, die das laufende bzw. nächste Viertel verlangt; das letzte auch alles, was zum Laufziel noch fehlt.
func goal_level() -> int:
	var due := Stage.LEVELS_PER_GOAL - goal_relief
	var quarter := current_quarter()
	return maxi(due, run_goal() - quarter_base(quarter)) if quarter == Stage.QUARTERS else due

func _roll_offer(rng: RandomNumberGenerator) -> void:
	offer = RunOffer.roll(self, rng)
	for card: Dictionary in offer.get("cards", []):
		lift_pack(card.get("pack"), rng)

## Bucht Karte index des offenen Angebots, alles oder nichts; charm (Platz in owned_charms) und block nennen, was weicht,
## und gelten nur, wo die Karte sie jetzt verlangt. Beleg {id, kind, shift, uid (Essenz oder Stempel), projector (+1, −1
## oder 0), money, charm, block}, −1 = keines; {} = nichts gebucht.
func book_offer(index: int, charm := -1, block := -1, _rng: RandomNumberGenerator = null) -> Dictionary:
	if offer.is_empty() or not shop_open() or index < 0 or index >= (offer["cards"] as Array).size():
		return {}
	var card: Dictionary = offer["cards"][index]
	var id := String(card["id"])
	var essence := String(card["essence"])
	var sells := RunOffer.needs_charm(self, id)
	var takes_block := RunOffer.TAKES_BLOCK.has(id)
	if not RunOffer.can_fulfil(self, id) or (essence != "" and not RunOffer.essence_free(self, essence)) \
			or (sells and (charm < 0 or charm >= owned_charms.size())) or (takes_block and not block_givable(block)):
		return {}
	var kind := String(offer["kind"])
	var shift := int(offer["shift"])
	var out := {"id": id, "kind": kind, "shift": shift, "uid": -1, "projector": 0, "money": 0,
		"charm": charm if sells else -1, "block": block if takes_block else -1}
	offer = {}  # vor dem ersten Signal: ein Hörer bucht nicht noch einmal
	match kind:
		RunOffer.AHEAD:
			run_goal_shift += shift
		RunOffer.BEHIND:
			goal_relief = -shift
			# Im letzten Viertel zählt meist das Laufziel: ohne dies wäre der Nachlaß leer.
			if current_quarter() == Stage.QUARTERS:
				run_goal_shift += shift
	if RunOffer.TAKES_PROJECTOR.has(id):
		if sells:
			out["money"] = charm_sell_value(charm)
			sell_charm(charm)
		_drop_projector()
		out["projector"] = -1
	if takes_block:
		_retire_block(block)
	if RunOffer.GIVES_PROJECTOR.has(id):
		_add_projector()
		_renew_projector_offer()
		out["projector"] = 1
	var pack: Pack = Pack.essence_card(essence) if essence != "" else card["pack"]
	if id == RunOffer.SWAP_ENERGY_STAMP:
		spend_energy(energy)
	if pack != null:
		out["uid"] = grant_pack(pack).pack_uid
	elif id == RunOffer.ESSENCE:
		out["money"] = RunOffer.ESSENCE_CASH
		add_money(RunOffer.ESSENCE_CASH)
	if id == RunOffer.PRESTIGE:
		prestige_pending = true
	stage_changed.emit()
	return out

func decline_offer() -> void:
	if offer.is_empty():
		return
	offer = {}
	stage_changed.emit()

## Hände einer vollen Etappe samt Zugabe.
func hands_per_stage() -> int:
	return playing_blocks().size() * USES_PER_BLOCK + (1 if perk(Upgrade.ENCORE) > 0 else 0)

## Blöcke, die der Lauf noch hat und in denen Würfel liegen.
func playing_blocks() -> Array[int]:
	var out: Array[int] = []
	out.assign(range(block_count()).filter(_block_plays))
	return out

func _block_plays(k: int) -> bool:
	return not retired_blocks.has(k) and not block_dice(k).is_empty()

## Läßt sich Block k für ein Angebot hergeben?
func block_givable(k: int) -> bool:
	var playing := playing_blocks()
	return shop_open() and playing.has(k) and playing.size() > RunOffer.MIN_BLOCKS

## Nimmt Block k für den Rest des Laufs aus dem Spiel.
func _retire_block(k: int) -> void:
	if not retired_blocks.has(k):
		retired_blocks.append(k)
	if k < block_uses.size():
		block_uses[k] = 0
	if chosen_block == k:
		chosen_block = -1
	var bench := bench_blocks()
	if not bench.is_empty():
		bench_block = bench[0]
	press_changed.emit()
	pool_changed.emit()

## ETAPPENBEGINN (der Laden schließt): Etappen-Marken zurück, die Balken stehen, wie die vorige sie ließ. Ein noch
## nicht genommener Topf verfällt nie, ein offenes Angebot schon. false = läuft schon oder verloren.
func begin_stage(rng: RandomNumberGenerator = null) -> bool:
	if not shop_open():
		return false
	if pot_payout_pending:
		take_pot()
	offer = {}  # nach take_pot, das eines auslegt
	opening_free_pack = false
	var from := stage
	if from != null:
		stage_number = stages_won + 1
		stage = null
	sit_out_block = sit_out_next
	sit_out_next = -1
	block_uses.clear()
	for k in block_count():
		block_uses.append(USES_PER_BLOCK if _block_plays(k) and k != sitting_out_block() else 0)
	chosen_block = -1
	hand_open = false
	encore_open = false
	hand_rerolls = 0
	hands_taken = 0
	stage_points = 0.0
	hand_log.clear()
	last_win = {}
	priced_fumbles = 0
	pressed_blocks.clear()
	bench_block = clampi(bench_block, 0, maxi(0, block_count() - 1))
	reset_stage_charms()
	_begin_rig_round()
	stage = Stage.new(stage_number, from, goal_level(), cost_scale(), quarter_base(current_quarter()))
	if BarRule.ENABLED and stage.goal_stage:
		_lay_rule(rng)
	if (stage.bars[Stage.CENTER]["kinds"] as Array).is_empty():
		stage.set_kinds(StageRewards.roll_kinds(self, stage, rng))
	pot_changed.emit()
	press_changed.emit()
	stage_changed.emit()
	return true

func _lay_rule(rng: RandomNumberGenerator) -> void:
	var rule := StageRewards.roll_rule(self, Stage.goal_index(stage_number), rng)
	if rule != null:
		stage.bars[Stage.CENTER]["rules"].append(rule)

## Etappen-Marken der Charms und Essenzen; Lumpensammler und Rampenlicht würfeln neu.
func reset_stage_charms() -> void:
	reset_stage_counters()
	var ids := charm_ids()
	if ids.has(Charm.RAG_COLLECTOR):
		_roll_lumpensammler_value()
	boomerang_used = false
	_set_boot_mult(0.0)
	rerolled_eyes = 0
	spotlight_combos.clear()
	if CharmEffects.has_spotlight(ids):
		var pool := DiceScoring.HAND_PRIORITY.duplicate()
		pool.shuffle()
		spotlight_combos.assign(pool.slice(0, CharmEffects.spotlight_count(paths)))

func _set_boot_mult(value: float) -> void:
	boot_mult = value
	for charm in owned_charms:
		if charm.id == Charm.BOOTSTRAP:
			charm.description = Charm.bootstrap_description(ScoreBreakdown.format_add(value) if value > 0.0 else "")

## Kristallkugel: die Ansage der nächsten Hand (keine im Laden), auch in die Beschreibung ihrer Exemplare.
func _roll_call(rng: RandomNumberGenerator = null) -> void:
	called_combo = ExpansionRig._weighted_key(CharmEffects.CALL_WEIGHTS, _rig_rng(rng)) \
		if stage_running() and charm_ids().has(Charm.CRYSTAL_BALL) else ""
	for charm in owned_charms:
		if charm.id == Charm.CRYSTAL_BALL:
			charm.description = Charm.crystal_ball_description(DiceScoring.label_for(called_combo) if called_combo != "" else "")

func uses_left(block: int) -> int:
	return block_uses[block] if block >= 0 and block < block_uses.size() else 0

## „Erste Hand“ der Charms, Essenzen und Module: die erste genommene der Etappe und in der Ziel-Etappe die erste
## an der Mitte.
func first_hand(bar := -1) -> bool:
	if hands_taken == 0:
		return true
	return bar == Stage.CENTER and at_goal(bar) and int(stage.bars[bar]["hands"]) == 0

## Hat der Block noch alle Einsätze? Ein zurückbekommener zählt als nicht gespielt.
func is_first_use(block: int) -> bool:
	return uses_left(block) >= USES_PER_BLOCK

## Letzter Einsatz des gewählten Blocks; ein geschenkter Einsatz schiebt ihn nur auf.
func last_use() -> bool:
	return uses_left(chosen_block) == 1

## Zähler des gewählten Blocks in dieser Etappe (MARK_…).
func block_mark(mark: String) -> int:
	return int((_block_marks.get(chosen_block, {}) as Dictionary).get(mark, 0))

func _mark_block(mark: String, count: int) -> void:
	var marks: Dictionary = _block_marks.get_or_add(chosen_block, {})
	marks[mark] = int(marks.get(mark, 0)) + maxi(0, count)

## Übrige Hände der Etappe; die laufende zählt mit, bis sie gebucht ist.
func hands_left() -> int:
	return _hands_in(block_uses, encore_open)

static func _hands_in(uses: Array[int], encore: bool) -> int:
	if encore:
		return 1
	var n := 0
	for left in uses:
		n += left
	return n

## Die Einsätze nach der laufenden Hand: {uses, encore}. Mit dem letzten öffnet einmal die Zugabe; nach ihr ist alles gespielt.
func _uses_after(refund: bool) -> Dictionary:
	var uses := block_uses.duplicate()
	if encore_open:
		uses.fill(0)
		return {"uses": uses, "encore": false}
	if uses_left(chosen_block) > 0 and not refund:
		uses[chosen_block] -= 1
	var encore := perk(Upgrade.ENCORE) > 0 and _hands_in(uses, false) <= 0
	if encore:
		for k in uses.size():
			uses[k] = 1 if _block_plays(k) and k != sitting_out_block() else 0
	return {"uses": uses, "encore": encore}

## Darf jetzt eine Hand beginnen (Block wählen, dann werfen)?
func can_start_hand() -> bool:
	return stage_running() and not hand_open

func can_choose_block(k: int) -> bool:
	return can_start_hand() and uses_left(k) > 0

## Wählt den Block der nächsten Hand; er bleibt gewählt, solange er Einsätze hat.
func choose_block(k: int) -> bool:
	if not can_choose_block(k):
		return false
	chosen_block = k
	stage_changed.emit()
	return true

## Darf der erste Wurf der Hand fallen?
func can_throw() -> bool:
	return can_choose_block(chosen_block)

## Die Hand ist zu Ende: ihr Block verliert den Einsatz, außer er bekommt ihn zurück.
func _close_hand(refund: bool) -> void:
	hand_open = false
	if chosen_block < 0 or chosen_block >= block_uses.size():
		return
	var after := _uses_after(refund)
	block_uses.assign(after["uses"])
	encore_open = after["encore"]
	if block_uses[chosen_block] <= 0 or encore_open:
		chosen_block = -1

## Bumerang: behält der Block bei der nächsten genommenen Hand seinen Einsatz?
func _boomerang_ready() -> bool:
	return CharmEffects.recycles_first_hand(charm_ids()) and not boomerang_used

## Urlader: bringt die nächste genommene Hand keine Punkte? Nur die allererste der Etappe, nie die erste an der Mitte.
func boot_mutes() -> bool:
	return hands_taken == 0 and charm_ids().has(Charm.BOOTSTRAP)

## Gießt eine Hand auf on (die Etappe oder ihre Kopie): erst ihr eigener Balken, dann was Charms weiterleiten, je Balken
## in einem Guß, die Mitte zuletzt.
## first: gilt sie an ihrem Balken als erste Hand. Belege in Folge, der erste ist der der Hand ({} = nicht erlaubt); die
## übrigen nennen in by ihre Charms.
func _pour_hand(on: Stage, bar: int, points: float, facts: Dictionary, first: bool, book: bool,
		rng: RandomNumberGenerator = null) -> Array[Dictionary]:
	var ids := charm_ids()
	on.side_passes = 1 + ids.count(Charm.SPARE_CANISTER)
	var settle := func(receipt: Dictionary) -> Dictionary:
		return _settle_receipt(receipt, rng) if book else receipt
	var lay := func() -> Callable:
		return _layer(rng) if book else Callable()
	var out: Array[Dictionary] = [on.assign(bar, points, facts, lay.call())]
	if out[0].is_empty():
		return out
	settle.call(out[0])
	var copied := points if first and ids.has(Charm.CARBON_PAPER) else 0.0
	var tapped := points * CharmEffects.BAR_TAP_SHARE * ids.count(Charm.BAR_TAP) if bar == Stage.CENTER else 0.0
	var spilled := float(out[0]["wasted"])
	var by: Array[String] = []
	if copied > 0.0:
		by.append(Charm.CARBON_PAPER)
	var side_by := by.duplicate()
	if tapped > 0.0:
		side_by.append(Charm.BAR_TAP)
	for i: int in [Stage.AMOUNT, Stage.RARITY]:
		if i != bar and copied + tapped > 0.0:
			out.append(settle.call(on.pour(i, copied + tapped)))
			out.back()["by"] = side_by
			spilled += float(out.back()["wasted"])
	var valve := minf(1.0, CharmEffects.RELIEF_VALVE_SHARE * ids.count(Charm.RELIEF_VALVE))
	var center := spilled * valve + (copied if bar != Stage.CENTER else 0.0)
	if center <= 0.0:
		return out
	for receipt in out:
		receipt["wasted"] = float(receipt["wasted"]) * (1.0 - valve)
	out.append(settle.call(on.pour(Stage.CENTER, center, lay.call())))
	if spilled * valve > 0.0:
		by.append(Charm.RELIEF_VALVE)
	out.back()["by"] = by
	return out

## Der Charm, der dem Block seinen Einsatz läßt ("" = keiner): Bumerang, sonst das Perpetuum mobile, wenn die Hand
## einen Seitenbalken füllt. Die Zugabe gibt nie einen zurück.
func _refund_by(receipts: Array[Dictionary]) -> String:
	if encore_open:
		return ""
	if _boomerang_ready():
		return Charm.RECYCLING
	if charm_ids().has(Charm.PERPETUAL_MOTION) and receipts.any(func(receipt: Dictionary) -> bool:
			return int(receipt["bar"]) != Stage.CENTER and bool(receipt["completed"])):
		return Charm.PERPETUAL_MOTION
	return ""

## Was die Bedingungen der Balken an der liegenden Hand prüfen; dice = Zahl der gewählten Würfel.
func hand_facts(dice: int) -> Dictionary:
	return {"dice": dice, "rerolls": hand_rerolls, "block": chosen_block, "first_use": is_first_use(chosen_block)}

## Bucht eine genommene Hand auf Balken bar, gewertet unter SEINEN Regeln; als LETZTE Buchung des Nehmens, denn
## sie kann die Etappe beenden. facts aus hand_facts, dazu mult (für den Urlader); bricht sie eine Bedingung, ist sie 0
## wert. {} = nicht erlaubt, sonst {refunded_by (Charm, "" = keiner), assignment (Beleg von _settle_receipt), flows (Belege
## der Charms, _pour_hand), lost, won, win}.
func book_hand(points: float, combo_key: String, bar: int, facts := {}, rng: RandomNumberGenerator = null) -> Dictionary:
	if stage == null or not stage.can_take(bar) or is_nan(points) or points < 0.0:
		return {}
	if not facts.is_empty() and not stage.broken(bar, facts).is_empty():
		points = 0.0
		combo_key = ""
	var played := {"combo": combo_key, "block": chosen_block}
	var first := first_hand(bar)
	if boot_mutes():
		points = 0.0
		_set_boot_mult(float(facts.get("mult", 0.0)) if combo_key != "" else 0.0)
	# Der Einsatz fällt vor dem Guß, das Perpetuum mobile liest ihn darum an einer Kopie ab.
	var refunded_by := _refund_by(_pour_hand(stage.copy(), bar, points, played, first, false))
	boomerang_used = boomerang_used or refunded_by == Charm.RECYCLING
	hands_taken += 1
	stage_points += points
	var level_before := run_level()
	if combo_key != "":
		combos_taken[combo_key] = int(combos_taken.get(combo_key, 0)) + 1
	_mark_block(MARK_HANDS, 1)
	_close_hand(refunded_by != "")
	var receipts := _pour_hand(stage, bar, points, played, first, true, rng)
	hand_log.append({"points": points, "fumble": false, "bar": bar, "levels": run_level() - level_before})
	var lost := _conclude(rng)
	stage_changed.emit()
	return {"refunded_by": refunded_by, "assignment": receipts[0], "flows": receipts.slice(1), "lost": lost,
		"won": stage.phase == Stage.Phase.WON, "win": last_win}

## Legt nach jedem vollen Durchgang der Mitte die nächsten Arten aus. Der Platz zählt über die ganze Hand: was der
## sichtbare Durchgang noch schuldet und die folgenden ankündigen, ist belegt.
func _layer(rng: RandomNumberGenerator) -> Callable:
	var center := stage.bars[Stage.CENTER]
	var owed: Array = (center["kinds"] as Array).slice(int(center["filled"]))
	var room := {}
	return func() -> Array[Dictionary]:
		if room.is_empty():
			room.merge(PotPrize.room_of(self))
			for slot: Dictionary in owed:
				StageRewards.reserve(room, slot, rng)
		return StageRewards.roll_kinds(self, stage, rng, room)

## Bucht, was der LETZTE Beleg der Etappe verdient hat: je vollem Abschnitt der Mitte Stücke als Beute, dann Charms. Dazu
## im Beleg: pieces ({step, section, item, extra} in Fallfolge), je Schritt view (die Balken-Ansicht an seinem Ende),
## flyer (Überflieger, Jackpotglocke).
func _settle_receipt(receipt: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var bar := int(receipt["bar"])
	var steps: Array[Dictionary] = receipt["steps"]
	var pieces: Array[Dictionary] = []
	var legendary := 0
	var room := {}
	for n in steps.size():
		var step := steps[n]
		var shown := stage.trail[n]
		for m in (step["kinds"] as Array).size():
			if room.is_empty():
				room = PotPrize.room_of(self)
			var section := int(step["sections"][m])
			var rolled := StageRewards.roll_pieces(self, stage, step["kinds"][m], rng, room)
			for piece in rolled:
				lift_pack(piece["item"].get("pack"), rng)
				pot.add_loot(piece["item"])
				pieces.append({"step": n, "section": section, "item": piece["item"], "extra": piece["extra"]})
				legendary += int(int(piece["item"]["tier"]) == Pack.RARITY_LEGENDARY)
			shown["earned"][section] = rolled
			if not step["completed"]:
				stage.note_earned(section, rolled)
		step["view"] = _bar_view(shown, bar, n > 0)
	stage.trail = []
	receipt["pieces"] = pieces
	if not pieces.is_empty():
		pot_changed.emit()
	receipt["flyer"] = _pay_bar_charms(int(receipt["level_after"]) - int(receipt["level_before"]) if bar == Stage.CENTER else 0,
		legendary)
	return receipt

func can_finish_stage() -> bool:
	return stage != null and stage.can_finish() and not hand_open

## BEENDEN: die gesicherte Etappe endet vor der letzten Hand, jede ungespielte bringt 1 ⚡ (Überlauf verfällt), die
## Zugabe keine. Beleg des Siegs, {} = nicht erlaubt.
func finish_stage(rng: RandomNumberGenerator = null) -> Dictionary:
	if not can_finish_stage() or not stage.finish():
		return {}
	var spare := 0 if encore_open else hands_left()
	if encore_open:
		encore_open = false
		block_uses.fill(0)
	_win_stage(rng, spare, spare - add_energy(spare))
	stage_changed.emit()
	return last_win

## Das Urteil nach jeder Buchung: bucht den Sieg genau einmal, liefert den Grund einer Niederlage.
func _conclude(rng: RandomNumberGenerator) -> String:
	if stage == null:
		return ""
	var reason := stage.conclude(hands_left())
	if stage.phase == Stage.Phase.WON and last_win.is_empty():
		_win_stage(rng)
	return reason

## Level des Laufs, die noch zu keiner abgeschlossenen Etappe gehören.
func stage_levels() -> int:
	var booked := 0
	for entry in stage_history:
		booked += int(entry["levels"])
	return run_level() - booked

func _book_history(number: int) -> void:
	while stage_history.size() < number - 1:
		stage_history.append({"levels": 0, "hands": []})
	stage_history.append({"levels": stage_levels(), "hands": hand_log.duplicate(true)})

## Die Etappe endet gewonnen (Buchung vor dem Licht): der Schwarzmarkt füllt sich nach, der Topf wartet aufs Nehmen
## (pot_payout_pending), ein geschafftes Viertel wird gebucht, erfüllt das Prestige-Angebot und verbraucht den Nachlaß. spare, energy_got:
## ungespielte Hände und was sie brachten; mended im Beleg: Dock-Plätze mit einer Ladung mehr (Flickenteppich).
func _win_stage(rng: RandomNumberGenerator, spare := 0, energy_got := 0) -> void:
	stages_won += 1
	if stage.goal_stage:
		if prestige_pending:
			prestige_deals += 1
		prestige_pending = false
		goal_relief = 0
		quarter_levels.append(stage.level())
	_book_history(stage.number)
	var over := run_won()
	priced_fumbles = 0  # die Etappe ist gewonnen, die Lampen gehen sofort aus
	restock_sold_secret_offers()
	_open_vault()
	rig.new_leg()
	_roll_rig_offers(rng)
	pot_payout_pending = not over  # nach dem letzten Viertel nützt die Beute nichts mehr
	pot_changed.emit()
	press_changed.emit()
	last_win = {"number": stage.number, "goal_stage": stage.goal_stage, "target": stage.target, "level": stage.level(),
		"quarter": stage.quarter, "run_level": stage.run_level(), "run_goal": run_goal(), "run_won": over,
		"levels": stage.levels_won(), "hands": spare, "energy": energy_got, "loot": pot.loot.duplicate(),
		"mended": _mend_patchwork()}

## Die gewerteten Kombinationen des Laufs, meistgespielte zuerst, bei Gleichstand die ranghöhere.
func usual_combos() -> Array[String]:
	var out: Array[String] = []
	out.assign(combos_taken.keys())
	out.sort_custom(func(a: String, b: String) -> bool:
		if combos_taken[a] != combos_taken[b]:
			return combos_taken[a] > combos_taken[b]
		return DiceScoring.hand_rank(a) < DiceScoring.hand_rank(b))
	return out

## Die Wertungs-Schlüssel, die nur an diesem Balken gelten ({} = kein Balken). Nie in Erkennung, Auswahl oder
## Fumble-Prüfung davor. Ohne rules bleiben nur die Marken Ziel und erste Hand.
func bar_score_ctx(bar: int, rules := true) -> Dictionary:
	if not stage_running() or bar < 0 or bar >= stage.bars.size():
		return {}
	var out := stage.score_ctx(bar, usual_combos()) if rules else {}
	out[DiceScoring.CTX_AT_GOAL] = at_goal(bar)
	out[DiceScoring.CTX_FIRST_HAND] = first_hand(bar)
	out[CharmEffects.CTX_MUTED] = boot_mutes()
	return out

## Schnitt je genommener Hand der Etappe (0 = noch keine).
func average_hand() -> float:
	return stage_points / float(hands_taken) if hands_taken > 0 else 0.0

## Ampel des Schnitts gegen die nötigen Punkte je Hand: ab dem 1,5-fachen „gut“, ab gleich „knapp“,
## darunter „rot“ ("" = noch kein Schnitt oder nichts nötig).
const MARGIN_GOOD_FACTOR := 1.5
const MARGIN_GOOD := "gut"
const MARGIN_TIGHT := "knapp"
const MARGIN_SHORT := "rot"

static func margin_of(average: float, need: float) -> String:
	if average <= 0.0 or need <= 0.0:
		return ""
	if average >= need * MARGIN_GOOD_FACTOR:
		return MARGIN_GOOD
	return MARGIN_TIGHT if average >= need else MARGIN_SHORT

## Die Etappe für alle Ansichten als reine Werte (Aufbau in scripts/core/CLAUDE.md).
## closing: nach dem Sieg der Ziel-Etappe noch das eben geschlossene Viertel; so lange zeigt es der Tisch.
func stage_state(closing := false) -> Dictionary:
	return _state_of(stage, block_uses, encore_open, hand_open, closing)

## Der Stand, wenn die liegende Hand mit points an Balken i geht, ohne zu buchen: {receipt (dazu won), flows (was Charms
## weiterleiten), refunded_by, state, lost_reason}. facts {combo} nennt die gewertete Kombination; Stücke, Ansichten und neue Arten zeigt er nicht.
func preview_assign(i: int, points: float, facts := {}) -> Dictionary:
	if stage == null:
		return {}
	var after := stage.copy()
	var receipts := _pour_hand(after, i, points, {"combo": facts.get("combo", ""), "block": chosen_block}, first_hand(i), false)
	var receipt := receipts[0]
	if receipt.is_empty():
		return {}
	var refunded_by := _refund_by(receipts)
	var then := _uses_after(refunded_by != "")
	var reason := after.conclude(_hands_in(then["uses"], then["encore"]))
	receipt["won"] = after.phase == Stage.Phase.WON
	return {"receipt": receipt, "flows": receipts.slice(1), "refunded_by": refunded_by, "state": _state_of(after, then["uses"], then["encore"], false),
		"lost_reason": reason}

const PHASE_SHOP := "shop"
const PHASE_NAMES := {Stage.Phase.RUNNING: "running", Stage.Phase.WON: "won", Stage.Phase.LOST: "lost"}
const BAR_KINDS: Array[String] = ["amount", "center", "rarity"]

## Die Zugabe im Stand: sie kommt noch, sie ist die nächste oder laufende Hand ("" = keine).
const ENCORE_AHEAD := "ahead"
const ENCORE_OPEN := "open"

func _state_of(shown: Stage, uses: Array[int], encore: bool, open: bool, closing := false) -> Dictionary:
	var left := _hands_in(uses, encore)
	var ahead := perk(Upgrade.ENCORE) > 0 and not encore and (shown == null or (shown.is_running() and left > 0))
	var bars: Array[Dictionary] = []
	if shown != null:
		for i in shown.bars.size():
			bars.append(_bar_view(shown.bars[i], i))
	var goal := _goal_view(shown, closing)
	var level := int(goal["level"])
	var need := (shown if shown != null else Stage.new(1, null, -1, cost_scale())).points_to(
		int(goal["base"]) + int(goal["target"]), int(goal["quarter"]))
	# Bis zum Viertelziel zählen auch die Hände der Etappen dazwischen.
	var hands := int(goal["away"]) * hands_per_stage() \
		+ (left + int(ahead) if shown != null and shown.phase != Stage.Phase.WON else 0)
	var per_hand := need / maxi(1, hands)
	var finishable := shown != null and shown.can_finish()
	return {"phase": PHASE_SHOP if shown == null else PHASE_NAMES[shown.phase],
		"number": stage_number, "goal": goal, "prestige": _prestige_view(int(goal["run"]["level"])), "bars": bars,
		"uses_left": uses.duplicate(), "uses_per_block": USES_PER_BLOCK, "chosen_block": chosen_block,
		"hands_per_stage": hands_per_stage(), "retired": retired_blocks.duplicate(),
		"hands_left": left, "hands_taken": hands_taken, "hand_log": hand_log.duplicate(), "history": stage_history.duplicate(), "hand_open": open,
		"level": level, "levels_won": shown.levels_won() if shown != null else 0,
		"secured": shown != null and shown.secured(), "can_finish": finishable and not open,
		"finish_energy": left if finishable and not encore else 0,
		"encore": ENCORE_OPEN if encore else (ENCORE_AHEAD if ahead else ""),
		"rise_chance": shown.rise_chance() if shown != null else Stage.rise_at(0),
		"odds": shown.odds() if shown != null else Stage.odds_at(0),
		"points_needed": need, "needed_per_hand": per_hand, "average_hand": average_hand(),
		"margin": margin_of(average_hand(), per_hand),
		"lost_reason": shown.lost_reason(left) if shown != null else "",
		"presses_left": presses_left(), "pressable": range(block_count()).map(block_pressable)}

## Das laufende, sonst das nächste Viertel. away zählt die Etappen, die bis zu seiner Ziel-Etappe noch beginnen, sie
## eingeschlossen (0 = sie läuft). level und target sind Level des Viertels, due dessen Pflicht ohne das Laufziel, base zählt der Lauf davor; run der ganze
## Lauf; quarters je Viertel {state ("done", "now", "ahead"), levels, target (für kommende, was nach Plan noch fehlt), factor}.
func _goal_view(shown: Stage, closing: bool) -> Dictionary:
	var begun := 0 if shown == null else shown.number
	# Ein gebuchtes Viertel zählt noch als das laufende, solange der Tisch es zeigt; das letzte bleibt stehen.
	var held := shown != null and shown.phase == Stage.Phase.WON and shown.goal_stage and (closing or run_won())
	var quarter := shown.quarter if held else current_quarter()
	var number := quarter * Stage.STAGES_PER_GOAL
	var target := shown.target if held else goal_level()
	var base := quarter_base(quarter)
	var total := shown.run_level() if shown != null else 0
	var level := total - base
	var quarters: Array[Dictionary] = []
	var planned := base + maxi(level, target) + Stage.LEVELS_PER_GOAL * maxi(0, Stage.QUARTERS - 1 - quarter)
	for n in range(1, Stage.QUARTERS + 1):
		quarters.append({"state": "done" if n < quarter or (n == quarter and run_won() and not closing) else ("now" if n == quarter else "ahead"),
			"levels": quarter_levels[n - 1] if n < quarter and n <= quarter_levels.size() else (level if n == quarter else 0),
			"target": target if n == quarter else (maxi(Stage.LEVELS_PER_GOAL, run_goal() - planned) if n == Stage.QUARTERS else Stage.LEVELS_PER_GOAL),
			"factor": Stage.growth_of(Stage.CENTER, 0, n)})
	return {"active": number == begun, "number": number, "quarter": quarter, "away": maxi(0, number - begun), "level": level, "target": target,
		"due": mini(target, Stage.LEVELS_PER_GOAL - (0 if held else goal_relief)), "lead": level - target, "base": base, "factor": Stage.growth_of(Stage.CENTER, 0, quarter), "quarters": quarters,
		"run": {"level": total, "goal": run_goal(), "left": maxi(0, run_goal() - total)}}

## now: was der Lauf zahlte, gäbe man jetzt auf; worth: der Wert des Levels selbst.
func _prestige_view(level: int) -> Dictionary:
	return {"now": Prestige.worth_of(self, true), "worth": Prestige.payout(level, cost_step, prestige_deals),
		"step": cost_step, "deals": prestige_deals, "pending": prestige_pending}

## So viel mal teurer sind die Balken dieses Laufs.
func cost_scale() -> float:
	return Prestige.start_scale(cost_step)

## fresh: die Stücke fielen eben erst und liegen sicher noch.
func _bar_view(bar: Dictionary, i: int, fresh := false) -> Dictionary:
	var kinds: Array[Dictionary] = []
	for k in (bar["kinds"] as Array).size():
		var slot: Dictionary = bar["kinds"][k]
		if slot.is_empty():
			kinds.append({})
			continue
		var earned: Array[Dictionary] = []
		for piece: Dictionary in bar["earned"][k]:
			var view := _piece_view(piece["item"])
			view["extra"] = bool(piece["extra"])
			view["home"] = bool(piece.get("home", false))
			view["shattered"] = not fresh and not view["home"] and not pot.has_loot(piece["item"])
			earned.append(view)
		kinds.append({"kind": slot["kind"], "label": PotPrize.KIND_NAMES[slot["kind"]], "big": slot["big"],
			"count": Stage.pieces_of(slot), "bonus": int(slot.get("bonus", 0)), "paid": k < int(bar["filled"]), "earned": earned})
	var rules: Array[Dictionary] = []
	for rule: BarRule in bar["rules"]:
		rules.append(_rule_view(rule, bar["combos"]))
	return {"kind": BAR_KINDS[i], "points": float(bar["points"]), "goal": float(bar["goal"]), "sections": int(bar["sections"]),
		"filled": int(bar["filled"]), "total": int(bar["total"]), "runs": int(bar["runs"]), "rules": rules, "kinds": kinds}

## Stück samt fertigem Text; item ist das PotPrize-Stück und wird nur gelesen.
static func _piece_view(item: Dictionary) -> Dictionary:
	if item.is_empty():
		return {}
	return {"item": item, "label": PotPrize.item_name(item), "name": PotPrize.short_name(item),
		"piece": String(item["kind"]), "tier": int(item["tier"])}

## combos: die Kombinationen, die eine Regel der Gruppe Kombination gerade sperrt; played: die in dieser Etappe hier gewerteten.
func _rule_view(rule: BarRule, played: Array) -> Dictionary:
	return {"id": rule.id, "group": rule.group, "name": rule.display_name, "value": rule.value(), "mark": rule.mark(),
		"text": rule.text(), "combos": Stage.ctx_of([rule], usual_combos(), played).get(DiceScoring.CTX_THROTTLED, [])}

## Flickenteppich: zahlt mit einer seiner Ladungen (false = keiner geladen). Ein Totem daneben bringt keine
## eigenen mit.
func use_patchwork() -> bool:
	var charm := _loaded_patchwork()
	if charm == null:
		return false
	_spend_patchwork(charm, 1)
	return true

## Ladungen eines vollen Flickenteppichs in diesem Lauf.
func patchwork_full() -> int:
	return ItemPath.amount(paths, ItemPath.charm(Charm.PATCHWORK_RUG))

func _spend_patchwork(charm: Charm, count: int) -> void:
	charm.spent_charges += count
	charm.description = Charm.patchwork_description(charm.charges_left(patchwork_full()), patchwork_full())

## Gemeistert: jede gewonnene Etappe bringt jedem Exemplar eine Ladung zurück; liefert deren Dock-Plätze.
func _mend_patchwork() -> Array[int]:
	var out: Array[int] = []
	if ItemPath.mastered(paths, ItemPath.charm(Charm.PATCHWORK_RUG)):
		for i in owned_charms.size():
			if owned_charms[i].id == Charm.PATCHWORK_RUG and owned_charms[i].spent_charges > 0:
				_spend_patchwork(owned_charms[i], -1)
				out.append(i)
	return out

func _loaded_patchwork() -> Charm:
	for charm in owned_charms:
		if charm.id == Charm.PATCHWORK_RUG and charm.charges_left(patchwork_full()) > 0:
			return charm
	return null

# --- Laden ---------------------------------------------------------------------------

## Ladenpreis-Faktor (Schwarze Katze, Rabattcode).
func shop_price_factor() -> float:
	return (1.0 - CharmEffects.black_cat_discount(farkle_count, charm_ids(), paths)) * rig.shop_price_factor(money)

## Ladenpreis einer Ware; jeder Preisschild-Aufrufer geht hier durch.
func shop_price(base: int) -> int:
	if base <= 0:
		return base
	return maxi(1, roundi(base * shop_price_factor()))

## Frankiermaschine: so viele Zahlen-Stempel prägt sie am Etappenende - je eines pro
## Meteor der Etappenende-Zeremonie (scene_root treibt Flug und grant).
const STAMP_PACKS := 2  # [U]

## Würfelt EINEN Zahlen-Stempel der Frankiermaschine aus - noch ohne grant: er liegt erst im Lager, wenn sein Meteor
## angekommen ist.
func roll_stamp_pack() -> Pack:
	return lift_pack(Pack.number_pack())

## Neue Glückszahl würfeln und sie in die Beschreibung jedes Lumpensammlers
## schreiben (die Karten-Instanzen, die der Dock live liest).
func _roll_lumpensammler_value() -> void:
	lumpensammler_value = randi_range(1, 6)
	for charm in owned_charms:
		if charm.id == Charm.RAG_COLLECTOR:
			charm.description = Charm.rag_collector_description(lumpensammler_value)

## Rampenlicht: eine gewertete Kombination im Licht wächst dauerhaft, jede einmal je Etappe.
## true = eingelöst (der Aufrufer spielt die Zeremonie).
func claim_spotlight(combo_key: String) -> bool:
	if not spotlight_combos.has(combo_key):
		return false
	spotlight_combos.erase(combo_key)
	combo_growth[combo_key] = growth_of(combo_key) + CharmEffects.spotlight_growth(paths)
	return true

## Dauerhaftes Wachstum einer Kombination (Basispunkte, Mult).
func growth_of(combo_key: String) -> Vector2i:
	return combo_growth.get(combo_key, Vector2i.ZERO)

## Was die Wertung als Grundwert-Zuwachs liest: das Wachstum des Laufs samt der Aufwertung der Kombination.
func scoring_combo_growth() -> Dictionary:
	var out := combo_growth.duplicate()
	for key: String in Upgrade.COMBO_STEPS:
		var bonus := Upgrade.combo_bonus(key, perk(Upgrade.combo(key)))
		if bonus != Vector2i.ZERO:
			out[key] = growth_of(key) + bonus
	return out

## Krit einer Reihe am Schluß der Hand (Aufwertung), 1 = keiner.
func row_crit(row: int) -> float:
	return Upgrade.row_crit_factor(row, perk(Upgrade.row_crit(row)))

func _row_crits() -> Dictionary:
	var out := {}
	for row in Upgrade.ROW_CRITS.size():
		if row_crit(row) > 1.0:
			out[row] = row_crit(row)
	return out

## Zuwachs einer Kombination - für die Anzeige ihrer Zeile.
func combo_bonus_of(combo_key: String) -> Vector2i:
	return scoring_combo_growth().get(combo_key, Vector2i.ZERO)

## Midashandschuh: oben liegende Seiten der gewerteten Würfel ohne Material werden dauerhaft Gold, Gold steigt eine
## Stufe, anderes Material bleibt. Liefert die veränderten Slots.
func apply_midas_glove(defs: Array[DieDefinition], face_indices: Array[int], participating: Array[int]) -> Array[int]:
	var gilded: Array[int] = []
	if not CharmEffects.midas_applies(charm_ids(), participating.size()):
		return gilded
	for i in participating:
		if i >= defs.size() or i >= face_indices.size():
			continue
		var face: int = face_indices[i]
		if face < 0 or face >= defs[i].materials.size():
			continue
		if defs[i].materials[face] == "":
			defs[i].set_face_material(face, DieMaterial.GOLD)
		elif defs[i].materials[face] != DieMaterial.GOLD or not defs[i].raise(face):
			continue
		gilded.append(i)
	if not gilded.is_empty():
		pool_changed.emit()
	return gilded

## Läßt sich der Charm auf Platz index aus- und einschalten? Ein Totem nicht, es folgt seinem Vorbild.
func charm_switchable(index: int) -> bool:
	return index >= 0 and index < owned_charms.size() and owned_charms[index].id == Charm.PROTECTION_MONEY \
		and ItemPath.mastered(paths, ItemPath.charm(Charm.PROTECTION_MONEY))

## Schaltet ihn um; false = nicht schaltbar.
func toggle_charm(index: int) -> bool:
	if not charm_switchable(index):
		return false
	owned_charms[index].switched_off = not owned_charms[index].switched_off
	return true

## Arbeitet der Charm auf Platz index? Ein Totem fragt den Charm, den es kopiert.
func charm_switched_on(index: int) -> bool:
	var model := index
	match owned_charms[index].id:
		Charm.PARROT_TOTEM:
			model = index - 1
		Charm.ECHO_TOTEM:
			model = index + 1
	return not (charm_switchable(model) and owned_charms[model].switched_off)

## Schutzgeld nach dem Nehmen, je Exemplar: jede gewertete Seite wächst dauerhaft. Es kostet je Seite, in
## Zählreihenfolge, solange das Geld reicht; am Meisterschritt einmal je Hand, und die Zahlung bestimmt den Zuwachs.
## {slots (gewachsen), paid, payers (Plätze der Charms, die zahlten)}.
func apply_protection_money(defs: Array[DieDefinition], face_indices: Array[int], order: Array[int]) -> Dictionary:
	var key := ItemPath.charm(Charm.PROTECTION_MONEY)
	var master := ItemPath.mastered(paths, key)
	var targets := order.filter(func(i: int) -> bool: return i < defs.size() and i < face_indices.size() \
		and face_indices[i] >= 0 and face_indices[i] < defs[i].faces.size())
	var grown: Array[int] = []
	var payers: Array[int] = []
	var paid := 0
	for charm in _resolved_charms():
		var slot := int(charm["slot"])
		if charm["id"] != Charm.PROTECTION_MONEY or targets.is_empty() or not charm_switched_on(slot):
			continue
		var before := paid
		var growth := ItemPath.amount(paths, key)
		if master:
			var payment := CharmEffects.protection_payment(money - paid)
			if payment <= 0:
				continue
			paid += payment
			growth = CharmEffects.protection_growth(payment)
		for i: int in targets:
			if not master:
				if money - paid < CharmEffects.PROTECTION_FEE:
					break
				paid += CharmEffects.PROTECTION_FEE
			defs[i].faces[face_indices[i]] += growth
			if not grown.has(i):
				grown.append(i)
		if paid > before:
			payers.append(slot)
	if paid > 0:
		add_money(-paid)
		pool_changed.emit()
	return {"slots": grown, "paid": paid, "payers": payers}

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

## Etappenzustand der Essenzen: die Hand-Zähler fangen neu an. Der Phosphor-Speicher NICHT - er sammelt über den ganzen Run.
## Alles hängt am Würfel-Exemplar, also an seiner Instanz-id - eine Def wandert
## nie zwischen Pool-Plätzen.
func reset_stage_counters() -> void:
	_block_marks.clear()
	stage_fumbles = 0
	free_throws_used = 0
	stage_dice_base = 0.0

## Gespeicherte Basispunkte dieses Würfel-Exemplars (0 = leer).
func phosphor_store(die: DieDefinition) -> float:
	if die == null or die.essence_id != Essence.PHOSPHORESCENCE:
		return 0.0
	return float(essence_phosphor_store.get(die.get_instance_id(), 0.0))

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
		essence_phosphor_store[key] = float(essence_phosphor_store.get(key, 0.0)) \
			+ float(step.get("base_contribution", 0.0))
		if keeps_mult:
			essence_phosphor_mult[key] = float(essence_phosphor_mult.get(key, 0.0)) \
				+ float(step.get("mult_contribution", 0.0))

## Schreibt die Hand-Zähler des Blocks fort (Dunkelkammer, Gewitterfront) und die beste Hand des Laufs.
func note_hand_counters(breakdown: Dictionary) -> void:
	_mark_block(MARK_TRIGGERS, int(breakdown.get("triggers", 0)))
	_mark_block(MARK_CRITS, int(breakdown.get("crits", 0)))
	best_hand = maxf(best_hand, float(breakdown.get("total", 0.0)))
	for step: Dictionary in breakdown.get("die_steps", []):
		stage_dice_base += float(step.get("base_contribution", 0.0))

## Blöcke, die in dieser Etappe keinen Einsatz mehr haben, ohne den gewählten; in der Zugabe alle übrigen.
func spent_blocks() -> int:
	return playing_blocks().filter(func(k: int) -> bool: return k != chosen_block and (uses_left(k) == 0 or encore_open)).size()

# --- Der Fumble ----------------------------------------------------------------------

## Übrige FREIWÜRFE der Etappe; −1 = der Lauf hat keinen.
func free_throws_left() -> int:
	var owned := perk(Upgrade.FREE_THROW)
	return maxi(0, owned - free_throws_used) if owned > 0 else -1

## Wer fängt den nächsten Fumble ab (Charm-id oder Upgrade.FREE_THROW, "" = niemand)? In dieser Folge; Löschgas prüft der Aufrufer davor.
func fumble_shield() -> String:
	if free_throws_left() > 0:
		return Upgrade.FREE_THROW
	return Charm.PATCHWORK_RUG if _loaded_patchwork() != null else ""

## Bucht den abgefangenen Fumble: wer ihn vergibt (fumble_shield), die Hand läuft weiter; "" = niemand.
func forgive_fumble() -> String:
	var by := fumble_shield()
	match by:
		Upgrade.FREE_THROW:
			free_throws_used += 1
		Charm.PATCHWORK_RUG:
			use_patchwork()
	return by

## Was jeder Fumble auslöst: Zähler, Aschewolke, Nachbrenner, Trostpreis (liefert seine Energie), Narbe.
func _count_fumble(volcanic: bool, ctx: Dictionary) -> int:
	_mark_block(MARK_FUMBLES, 1)
	farkle_count += 1
	if volcanic:
		ash_fumbles += 1
	_arm_afterburners()
	var minted := CharmEffects.fumble_energy(charm_ids())
	if minted > 0:
		add_energy(minted)
	var dice: Array[DieDefinition] = []
	dice.assign(ctx.get("dice", []))
	var faces: Array[int] = []
	faces.assign(ctx.get("faces", []))
	scar_fumble_dice(dice, faces)
	return minted

## Galgenfrist: füllt jeden Balken um einen Anteil des Fehlenden, mehrere nacheinander; je Balken ein Beleg.
func _fill_bars(rng: RandomNumberGenerator) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var copies := charm_ids().count(Charm.GALLOWS_REPRIEVE)
	if copies <= 0 or not stage_running():
		return out
	var percent := ItemPath.amount(paths, ItemPath.charm(Charm.GALLOWS_REPRIEVE))
	for i: int in [Stage.CENTER, Stage.AMOUNT, Stage.RARITY]:
		var receipt := stage.fill_missing(i, percent, copies)
		if not receipt.is_empty():
			out.append(_settle_receipt(receipt, rng))
	return out

## DIE Buchung eines echten Fumbles: Zähler (_count_fumble), Scherbengeld, Beute nach next_fumble_cost(), Einsatz des
## Blocks, Galgenfrist, Sieg oder Niederlage. Punkte in den Balken nimmt er nie.
## ctx {dice: Array[DieDefinition], faces: Array[int], rng}.
func book_fumble(volcanic: bool, ctx: Dictionary = {}) -> Dictionary:
	var rng: RandomNumberGenerator = ctx.get("rng", null)
	var cost := next_fumble_cost()
	stage_fumbles += 1
	priced_fumbles += 1
	hand_log.append({"points": 0.0, "fumble": true, "bar": -1, "levels": 0})
	var level_before := run_level()
	var minted := _count_fumble(volcanic, ctx)
	var loot_lost := pot.shatter_loot(int(cost["items"]), rng, loot_safe())
	var shards := CharmEffects.farkle_shard_income((ctx.get("dice", []) as Array).size(), charm_ids(), loot_lost.size(), paths)
	if shards > 0:
		add_money(shards)
	_close_hand(false)
	var eased: Array[Dictionary] = []
	var lost := ""
	if stage_running():
		eased = _fill_bars(rng)
		hand_log.back()["levels"] = run_level() - level_before
		lost = _conclude(rng)
		stage_changed.emit()
	pot_changed.emit()
	return {"loot_lost": loot_lost, "energy": minted, "money": shards, "cost": cost, "eased": eased, "lost": lost,
		"win": last_win}

## Versicherung: so viele der seltensten Stücke Beute zerstört kein Fumble.
func loot_safe() -> int:
	return perk(Upgrade.INSURANCE)

## Preis des nächsten Fumbles der Etappe: {n, items (Stücke Beute, soweit unversicherte liegen)}. Die EINE Quelle für
## Ankündigung und Buchung.
func next_fumble_cost() -> Dictionary:
	var n := priced_fumbles + 1
	return {"n": n, "items": clampi(rig.loot_loss(n) - charm_ids().count(Charm.BACKUP_COPY), 0, pot.exposed(loot_safe()).size())}

## Neonmarker: die materiallosen Würfel dieses Zuges wachsen in den Zähler des Blocks.
func note_bare_dice(count: int) -> void:
	_mark_block(MARK_BARE, count)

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

## Alle Essenzen im Besitz: auf Würfeln und als Karte im Lager. Grundlage der Unikat-Sperre.
func owned_essence_ids() -> Array[String]:
	var ids := pool_essence_ids()
	for pack in owned_packs:
		if pack.targets_die() and not ids.has(pack.essence_id):
			ids.append(pack.essence_id)
	return ids

## Die Essenzen auf den Würfeln des Vorrats (Essenz-Charms liegen nur mit ihrer Essenz im Pool aus).
func pool_essence_ids() -> Array[String]:
	var ids: Array[String] = []
	for die in owned_pool:
		if die.essence_id != "" and not ids.has(die.essence_id):
			ids.append(die.essence_id)
	return ids

## Vom Spieler IGNORIERT: ids von Charms und Richtungen (CharmWay), die in diesem Lauf nicht mehr ausliegen.
var ignored: Array[String] = []

## Was ausliegen darf: die EINE Quelle für Regal, Schwarzmarkt, Topf und Etappen-Löhne. Der Meisterschritt des Kryptons
## IST die Tarnkappe, sie liegt dann nicht mehr aus.
func offerable_charms() -> Array[Charm]:
	var pool := Charm.offerable(Charm.all(), pool_essence_ids())
	if not ignored.is_empty():
		pool = pool.filter(func(charm: Charm) -> bool: return not ignored.has(charm.id))
	if not ItemPath.mastered(paths, ItemPath.essence(Essence.KRYPTON)):
		return pool
	return pool.filter(func(charm: Charm) -> bool: return charm.id != Charm.CAMOUFLAGE)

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

# --- Nebenwetten aus dem Topf (docs/plan_wetten_aus_dem_topf.md) -------------------

## Liegen Wetten aus? Geparkt: nur mit dem Schalter.
func side_bets_open() -> bool:
	return SideBet.ENABLED

## Liegt der Einsatz im Topf?
func can_place_side_bet(bet: SideBet) -> bool:
	return bet != null and side_bets_open() and not active_side_bets.has(bet) and pot.has_loot(bet.stake_item)

## Setzt eine Nebenwette: der Einsatz verläßt den Topf sofort und liegt bis zur Abrechnung vor
## jedem Fumble sicher. false = nichts gebucht.
func place_side_bet(bet: SideBet) -> bool:
	if not can_place_side_bet(bet):
		return false
	bet.awarded.clear()
	pot.take_loot(bet.stake_item)
	active_side_bets.append(bet)
	pot_changed.emit()
	side_bets_changed.emit()
	return true

## Rechnet alle Wetten gegen die Bilanz der Etappe ab und leert die Auslage: Gewinne und zurückkehrende
## Einsätze werden Beute (bet.awarded), verlorene Einsätze sind fort. Liefert die gewonnenen.
func resolve_side_bets(result: Dictionary) -> Array[SideBet]:
	var won: Array[SideBet] = []
	while not active_side_bets.is_empty():
		var bet: SideBet = active_side_bets.pop_front()
		if not bet.evaluate(result):
			continue
		won.append(bet)
		bet.awarded.clear()
		bet.awarded.append(bet.prize)
		pot.add_loot(bet.prize)
		if bet.returns_stake:
			bet.awarded.append(bet.stake_item)
			pot.add_loot(bet.stake_item)
	if not won.is_empty():
		pot_changed.emit()
	side_bets_changed.emit()
	return won

# --- Der Topf ----------------------------------------------------------------------

## Gesetzt vom Sieg der Etappe, gelöscht von take_pot: nur dann wird genommen.
var pot_payout_pending := false
## Das Einkommen der Etappe ist gezahlt (round_cleared_income ist idempotent).
var _round_income_paid := false

## Überflieger und Jackpotglocke, schon gebucht (CharmEffects.bar_income_entries).
func _pay_bar_charms(levels: int, legendary: int) -> Array[Dictionary]:
	var out := CharmEffects.bar_income_entries(charm_ids(), levels, legendary)
	for entry in out:
		add_money(int(entry["amount"]))
	return out

## Die gewonnene Etappe endet: Grundeinkommen und Wartungsvertrag zahlen, einmal ({} = schon gezahlt).
func round_cleared_income() -> Dictionary:
	if _round_income_paid:
		return {}
	_round_income_paid = true
	var keep := rig.keep_income()
	add_money(STAGE_INCOME + keep)
	return {"money": STAGE_INCOME + keep, "base": STAGE_INCOME, "keep": keep}

## Der Topf der gewonnenen Etappe ({} = nichts wartet): bucht die ganze Beute atomar und legt DANACH das Angebot aus
## (offer), denn seine Karten lesen Energie, Projektoren und Essenzen. Beleg von _book_items, dazu {loot}.
func take_pot(rng: RandomNumberGenerator = null) -> Dictionary:
	if not pot_payout_pending:
		return {}
	if stage != null:
		for pieces: Array in stage.bars[Stage.CENTER]["earned"]:
			for piece: Dictionary in pieces:
				if pot.has_loot(piece["item"]):
					piece["home"] = true
	var loot := pot.clear_loot()
	pot_payout_pending = false
	var out := _book_items(loot)
	_roll_offer(rng)
	pot_changed.emit()
	out["loot"] = loot
	return out

## Bucht fertige Stücke (PotPrize) an ihren Platz. Stempel und Essenzen ins
## Lager, Module als from_pot nach pending_parts, Charms in freie Projektoren; was
## keinen Platz mehr findet, zahlt seinen Ladenpreis. Projektoren und Powerbanks zuerst, damit Charms und
## Energie ihren Platz finden. {money, energy, packs, parts, part_sources, uids, charms, powerbanks, projectors};
## part_sources[i] ist das Stück der Beute, aus dem parts[i] wurde.
func _book_items(items: Array[Dictionary]) -> Dictionary:
	var money_got := 0
	var energy_got := 0
	var packs: Array[Pack] = []
	var parts: Array[ComboPart] = []
	var part_sources: Array[ComboPart] = []
	var uids: Array[int] = []
	var charms_got: Array[String] = []
	var powerbanks := 0
	var added_projectors := 0
	for item in items:
		match String(item.get("kind", "")):
			PotPrize.ITEM_PROJECTOR:
				if projectors < MAX_PROJECTORS:
					_add_projector()
					_renew_projector_offer()
					added_projectors += 1
				else:
					money_got += PotPrize.shop_price(item)
			PotPrize.ITEM_POWERBANK:
				if powerbank_price() >= 0:
					storage_rows += 1
					powerbanks += 1
				else:
					energy_got += int(PotPrize.ENERGY_AMOUNTS[POWERBANK_RARITY])
	for item in items:
		match String(item.get("kind", "")):
			PotPrize.ITEM_STAMP, PotPrize.ITEM_SOUL:
				var pack: Pack = item["pack"]
				packs.append(pack)
				uids.append(_stash_pack(pack, false).pack_uid)  # geordnet wird einmal am Ende: eine Riesenhand bringt Tausende
			PotPrize.ITEM_PART:
				if can_place(item["part"] as ComboPart):
					parts.append(stash_part(item["part"] as ComboPart, false, true))
					part_sources.append(item["part"] as ComboPart)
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
	if powerbanks > 0:
		energy_changed.emit(energy)
	energy_got -= add_energy(energy_got)
	if money_got > 0:
		add_money(money_got)
	if not packs.is_empty():
		_sort_packs()
		packs_changed.emit()
	return {"money": money_got, "energy": energy_got, "packs": packs, "parts": parts, "part_sources": part_sources, "uids": uids,
		"charms": charms_got, "powerbanks": powerbanks, "projectors": added_projectors}

## Topf für Körper und Anzeigen: Beute, Fumbles der Etappe, next_fumble_cost() und ob er aufs Nehmen wartet.
func pot_state() -> Dictionary:
	return {"loot": pot.loot.duplicate(), "fumbles": priced_fumbles, "next_fumble": next_fumble_cost(),
		"payout": pot_payout_pending}

## --- Energie (⚡) & Schwarzmarkt -----------------------------------------------
## Die Börse ist GEDECKELT; Überlauf verfällt.

## Der Deckel wächst NUR in Fünferschritten, damit eine neue Stufe als "eine Gruppe
## des Energie-Rings erwacht" lesbar ist - nie als krumme Zahl.
const ENERGY_ROW := 5
## Mehr fasst der Ring nicht, was immer den Deckel künftig hebt.
const ENERGY_CAP_LIMIT := 50
## Fünfergruppen, mit denen der Lauf beginnt (Deckel 20).
const START_ENERGY_ROWS := 4

## Zwei gleichwertige Schubfächer; jedes würfelt aus demselben Bestand.
const SECRET_BAYS := 2
## Dazu der TRESOR: er öffnet nach dem ersten Viertel, zuerst mit einem Projektor.
const SECRET_BAYS_MAX := SECRET_BAYS + 1
## ⚡-Preis eines Schwarzmarkt-Charms je Seltenheit; jeder paßt in den Speicher des Laufbeginns.
const SECRET_CHARM_PRICES := {Charm.RARITY_RARE: 5, Charm.RARITY_EPIC: 8, Charm.RARITY_LEGENDARY: 12}
## Chance eines Fachs auf einen Charm (ab selten, nie zwei zugleich).
const SECRET_CHARM_CHANCE := 0.35
static var secret_charm_chance := SECRET_CHARM_CHANCE

## Stärken der Sonderposten-Karte: Zellen auf EINER Karte, ⚡-Preis und
## Ziehgewicht. Der Schwarzmarkt verkauft nie mehr als eine Karte auf einmal - je
## stärker, desto seltener.
const SECRET_SPECIAL_GRADES := [
	{"cells": 2, "price": 6, "weight": 3},
	{"cells": 3, "price": 9, "weight": 2},
	{"cells": 4, "price": 12, "weight": 1},
]
## Dasselbe für den POINTER: er kopiert eine ganze Seite, darum fast immer nur ein Pfeil.
const SECRET_POINTER_GRADES := [
	{"cells": 1, "price": 4, "weight": 12},
	{"cells": 2, "price": 7, "weight": 4},
	{"cells": 3, "price": 10, "weight": 1},
]
## Preis des Neuwurfs EINES Fachs - flach, jedes Mal derselbe (seit 2026-11-26 je Fach).
const SECRET_REROLL_BASE := 1
## Was nach Projektor, Powerbank und Charm bleibt: ein Drittel Essenz-Paket „Hinterzimmer“, sonst Sonderbestand.
const SECRET_SOUL_CHANCE := 0.34
## ⚡-Preis des Essenz-Pakets „Hinterzimmer“ je Seltenheit. [U]
const SECRET_SOUL_PACK_PRICES := {Pack.RARITY_RARE: 10, Pack.RARITY_EPIC: 14, Pack.RARITY_LEGENDARY: 20}
## Charms und Essenz-Pakete des Schwarzmarkts beginnen hier (shop_odds).
const SECRET_FROM := Pack.RARITY_RARE

## Schlüssel eines Angebots (Single Source of Truth wie die id-Konstanten).
const OFFER_KIND := "kind"
const OFFER_ITEM := "item"
const OFFER_PRICE := "price"
const OFFER_SOLD := "sold"
const KIND_CHARM := "charm"
const KIND_ENGRAVING := "engraving"
## Das Essenz-Paket „Hinterzimmer“ (CardPack, secret); gekauft öffnet es sofort.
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

## Die EINE Seltenheit der Powerbank, im Topf wie im Schwarzmarkt.
const POWERBANK_RARITY := Pack.RARITY_EPIC

## Zusätzliche Fünfergruppen der Börse: Powerbanks aus Topf und Schwarzmarkt.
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

## Fälliger ⚡-Preis EINES Angebots: erst der Anteil der Schwarzen Katze, dann der feste Nachlaß der Hehlerware, nie
## unter 1. Einzige Quelle für Anzeige, Bezahlbarkeit und Abbuchung.
func secret_offer_price(offer: Dictionary) -> int:
	var price := int(offer.get(OFFER_PRICE, 0))
	if price <= 0:
		return price
	var ids := charm_ids()
	price = roundi(price * (1.0 - CharmEffects.black_cat_secret_discount(farkle_count, ids, paths)))
	price -= CharmEffects.secret_price_cut(ids)

	return maxi(1, price)

## Würfelt NUR Platz index neu, auch einen verkauften; false, wenn die Energie nicht reicht.
func reroll_secret_offer(index: int) -> bool:
	if index < 0 or index >= secret_stock.size() or not shop_open():
		return false
	var cost := secret_reroll_cost()
	if energy < cost:
		return false
	spend_energy(cost)

	secret_rerolls += 1
	secret_stock[index] = _secret_offer_for(index)
	secret_stock_changed.emit()
	return true

## Nach jedem gewonnenen Kampf: verkaufte Schubfächer werden gratis neu bestückt,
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

## Ein Projektor kam nicht aus dem Schwarzmarkt: der dort ausliegende kostet jetzt den nächsten Preis; sind alle Ports
## belegt, liegt andere Ware da.
func _renew_projector_offer() -> void:
	for index in secret_stock.size():
		var shown := secret_stock[index]
		if shown[OFFER_KIND] != KIND_PROJECTOR or bool(shown[OFFER_SOLD]):
			continue
		secret_stock[index] = _vary_offer(_secret_offer(KIND_PROJECTOR, null, projector_price())) \
			if projectors < MAX_PROJECTORS else _secret_offer_for(index)
		secret_stock_changed.emit()

## Fächer, die der Lauf schon hat.
func secret_bays() -> int:
	return SECRET_BAYS_MAX if stages_won >= Stage.STAGES_PER_GOAL else SECRET_BAYS

## Das erste geschaffte Viertel öffnet den Tresor. Darin liegt ein Projektor, außer ein anderes Fach
## führt ihn schon oder alle Ports sind belegt; danach ist es ein Fach wie jedes.
func _open_vault() -> void:
	if secret_stock.size() >= secret_bays():
		return
	var index := secret_stock.size()
	if projectors < MAX_PROJECTORS and not _secret_listed(KIND_PROJECTOR, index):
		secret_stock.append(_vary_offer(_secret_offer(KIND_PROJECTOR, null, projector_price())))
	else:
		secret_stock.append(_secret_offer_for(index))
	secret_stock_changed.emit()

## Findet das angebotene Modul keinen Platz? Im Bearbeitungs-Fenster (editable) verdrängt es ein
## gestecktes, dann sperrt auch das volle Brett nicht.
func secret_part_blocked(offer: Dictionary, editable := false) -> bool:
	return offer.get(OFFER_KIND) == KIND_PART and not editable and not can_place(offer[OFFER_ITEM] as ComboPart)

## Darf der eigene Charm auf Platz leaves für den Charm in Fach index weichen? Das Fach kostet die volle Energie,
## der Verkaufswert kommt als Geld.
func can_swap_secret_charm(index: int, leaves: int) -> bool:
	if index < 0 or index >= secret_stock.size():
		return false
	var offer := secret_stock[index]
	return offer[OFFER_KIND] == KIND_CHARM and not bool(offer[OFFER_SOLD]) and energy >= secret_offer_price(offer) \
		and can_swap_charm(leaves, 0)

## Kauft Platz index; je Auslage einmal, der verkaufte Platz bleibt leer. editable = das
## Bearbeitungs-Fenster des Aufrufers: nur dann verkauft sich ein Modul bei vollem Brett.
## leaves = der eigene Charm, der am vollen Dock weicht.
func buy_secret_offer(index: int, editable := false, leaves := -1) -> bool:
	if index < 0 or index >= secret_stock.size() or not shop_open():
		return false
	var offer := secret_stock[index]
	var price := secret_offer_price(offer)
	if bool(offer[OFFER_SOLD]) or energy < price:
		return false
	# Am vollen Dock nur im TAUSCH; ohne ihn bleibt der Charm liegen, die Energie wird nicht abgebucht.
	if offer[OFFER_KIND] == KIND_CHARM and charms_full() and not can_swap_secret_charm(index, leaves):
		return false
	if secret_part_blocked(offer, editable):
		return false
	if offer[OFFER_KIND] == KIND_PROJECTOR and projectors >= MAX_PROJECTORS:
		return false
	if offer[OFFER_KIND] == KIND_POWERBANK and powerbank_price() < 0:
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
			if charms_full():
				sell_charm(leaves)
			_grant_charm(charm)
		KIND_SOUL_PACK:
			# Öffnet sofort; die Wahl wartet in pending_pack_choices.
			_open_pack((offer[OFFER_ITEM] as CardPack).duplicate(), null)
		KIND_PART:
			var part: ComboPart = offer[OFFER_ITEM]
			stash_part(part, false, false, not can_place(part))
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

## Die Ware EINES Fachs, der Reihe nach: Projektor, Powerbank, Charm, Essenz-Paket, Sonderbestand.
## Projektor, Powerbank, Charm und Paket liegen nie in beiden Fächern zugleich.
func _secret_offer_for(index: int) -> Dictionary:
	return _vary_offer(_roll_secret_offer(index))

## Der Preis schwankt wie im Regal, aber nie über den Speicher hinaus, in den der Grundpreis paßt.
func _vary_offer(offer: Dictionary) -> Dictionary:
	var base := int(offer[OFFER_PRICE])
	offer[OFFER_PRICE] = mini(ShopStock.vary_price(base), maxi(base, energy_cap()))
	return offer

func _roll_secret_offer(index: int) -> Dictionary:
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
		var souls := CardPack.secret_soul_pack(Pack.pick_rarity(shop_odds(SECRET_FROM), SECRET_SOUL_PACK_PRICES.keys()))
		return _secret_offer(KIND_SOUL_PACK, souls, int(SECRET_SOUL_PACK_PRICES[souls.rarity]))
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
## Grundpreis.
func _secret_part_offer() -> Dictionary:
	var part := ComboPart.roll_secret()
	return _secret_offer(KIND_PART, part, secret_energy_price(part.price))

## ⚡-Preis eines Schwarzmarkt-Charms.
static func secret_charm_price(charm: Charm) -> int:
	return int(SECRET_CHARM_PRICES.get(charm.rarity, SECRET_CHARM_PRICES[Charm.RARITY_LEGENDARY]))

## Ein Charm ab selten, den der Spieler weder besitzt noch in der Auslage
## hat, seine Seltenheit nach shop_odds. Leer, wenn keiner bleibt.
func _secret_charm_offer() -> Dictionary:
	var taken := owned_charm_ids()
	for offer in secret_stock:
		if offer[OFFER_KIND] == KIND_CHARM:
			var listed: Charm = offer[OFFER_ITEM]
			taken.append(listed.id)
	var pool: Array[Charm] = []
	# Auch das Hinterzimmer führt keinen Essenz-Charm, dessen Essenz fehlt.
	for charm in offerable_charms():
		if SECRET_CHARM_PRICES.has(charm.rarity) and not taken.has(charm.id):
			pool.append(charm)
	if pool.is_empty():
		return {}
	var picked := ShopStock.pick_charm(pool, shop_odds(SECRET_FROM), paths)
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
	lift_pack(item as Pack)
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

## Debug: eine gewonnene Etappe mehr, ohne Beute, Auszahlung und Angebot; eine laufende wird dabei zur nächsten. Ein Ziel
## gilt als erreicht, dafür steigt die Mitte notfalls auf sein Level.
func debug_add_stage(rng: RandomNumberGenerator = null) -> void:
	# Das Ende des Laufs gibt es nur durch Spielen.
	if stages_won + 1 >= Stage.LAST_STAGE:
		return
	_debug_open_stage()
	var number := stages_won + 1
	if Stage.is_goal_stage(number):
		var base := quarter_base(current_quarter())
		stage.debug_add_levels(maxi(0, base + goal_level() - stage.run_level()))
		quarter_levels.append(stage.run_level() - base)
		goal_relief = 0
		prestige_deals += int(prestige_pending)
		prestige_pending = false
	_book_history(number)
	hand_log.clear()
	stages_won = number
	stage.number += 1
	stage_number = stage.number
	stage.goal_stage = Stage.is_goal_stage(stage.number)
	stage.quarter = Stage.goal_index(stage.number)
	stage.base = quarter_base(stage.quarter)
	stage.target = goal_level()
	if stages_won >= Stage.STAGES_PER_GOAL:
		_open_vault()
	_debug_stage_done(rng)

## Debug: Level für die Mitte, ohne Beute.
func debug_add_levels(levels: int, rng: RandomNumberGenerator = null) -> void:
	_debug_open_stage()
	stage.debug_add_levels(levels)
	_debug_stage_done(rng)

## Vor der ersten Etappe gibt es noch keine Balken: eine gewonnene Etappe 0 trägt sie.
func _debug_open_stage() -> void:
	if stage != null:
		return
	stage = Stage.new(1, null, goal_level(), cost_scale())
	stage.phase = Stage.Phase.WON
	stage.number = 0
	stage_number = 0

func _debug_stage_done(rng: RandomNumberGenerator) -> void:
	if (stage.bars[Stage.CENTER]["kinds"] as Array).is_empty():
		stage.set_kinds(StageRewards.roll_kinds(self, stage, rng))
	pot_changed.emit()
	stage_changed.emit()

## Debug: jede Seite jedes Pool-Würfels bekommt eine Zufallszahl 1..2000.
func debug_randomize_faces(rng: RandomNumberGenerator = null) -> void:
	for die in owned_pool:
		for face in die.faces.size():
			die.faces[face] = rng.randi_range(1, 2000) if rng != null else randi_range(1, 2000)
	pool_changed.emit()

## Verteilt Essenzen über den ganzen Pool. Der EINZIGE Weg im Spiel, der eine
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
		# Mehr Würfel als Essenzen: Unikate bleiben Unikate, der Rest wiederholt.
		var essence: Essence = deck[i] if i < deck.size() else repeatable.pick_random()
		owned_pool[i].essence_id = essence.id
	pool_changed.emit()

## Nimmt jedem Pool-Würfel die Essenz.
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

# --- Expansions (docs/plan_apparate_und_topf_bau.md) ------------------------------------
# Aufrufreihe je Hand, für RoundEngine und scene_root gleich:
#   begin_hand() → note_throw(pit) → [Neuwurf ohne Verbesserung: Löschgas,
#   forgive_fumble(), dann resolve_failed_reroll(...)] → roll_hand_chance(...) → note_take(...).

var rig := ExpansionRig.new()
## Geparkt (ExpansionRig.ENABLED); „Runde“ heißt in diesem Abschnitt Etappe.
## Wahl nach Etappe 1–2 (ids), nach 3 (gehobene Patches) und 4 (Firmware); leer = keine Wahl offen.
var expansion_offers: Array[String] = []
var firmware_offers: Array[Patch] = []
## Dauerhaftes Shader-Wachstum je Kombination: key -> Vector2(Basis, Mult), mit Bruchteilen.
var shader_growth: Dictionary = {}
## Bericht des letzten Rundenbeginns: {forgiven, money, energy}.
var rig_round_begin: Dictionary = {}
## Block der laufenden Hand in der Runde (0..; −1 vor dem ersten Wurf) - der Autopilot liest ihn.
var rig_block := -1
## Der erste Wurf der Runde ist gefallen: die Ansage steht fest.
var rig_round_thrown := false
var _rig_round_ended := false
## Rig-Stand vor dem letzten Neuwurf (Rollback, Undo); {} = kein Neuwurf liegt.
var _throw_snapshot: Dictionary = {}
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
## Hand-Zustand, den dieser Lauf für die Charms führt (hand-weit, keine Plätze).
func charm_score_ctx() -> Dictionary:
	return {CharmEffects.CTX_CALLED: called_combo, CharmEffects.CTX_BOOT_MULT: boot_mult,
		CharmEffects.CTX_REROLLED_EYES: rerolled_eyes, CharmEffects.CTX_LEVEL: run_level(),
		CharmEffects.CTX_STAGE_DICE: stage_dice_base, CharmEffects.CTX_SPENT_BLOCKS: spent_blocks(),
		DiceScoring.CTX_PATHS: paths, DiceScoring.CTX_ROW_CRITS: _row_crits(), CharmEffects.CTX_PATH_PAID: path_paid}

func rig_score_ctx() -> Dictionary:
	if rig.is_empty():
		return {}
	return {DiceScoring.CTX_RIG: rig, DiceScoring.CTX_RIG_FACTS: {"money": money,
		"block": maxi(0, rig_block), "shader": shader_growth}}

# --- Erwerb ---

## Fakten für die Wahl nach der Etappe: Material-Seiten, Quarz-Seiten und Quellen erneuter Auslösungen.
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
	for row: int in combo_parts:
		for part in parts_of(row):
			if part != null and (RETRIGGER_PARTS.has(part.id) or part.id == ComboPart.SHUNT and part.level > 1):
				retriggers += 1
	return {"materials": materials, "quartz": quartz, "retriggers": retriggers}

const RETRIGGER_CHARMS: Array[String] = [Charm.ECHO_CHAMBER, Charm.TAIL_LIGHT, Charm.SIX_PACK,
	Charm.RABBITS_FOOT, Charm.AMALGAM, Charm.CAMOUFLAGE, Charm.EQUAL_GRIND]
const RETRIGGER_SOULS: Array[String] = [Essence.OXYGEN, Essence.SOLAR_WIND, Essence.LIGHT_PILLAR,
	Essence.MIDNIGHT_SUN]
const RETRIGGER_PARTS: Array[String] = [ComboPart.RELAY, ComboPart.OUTPUT_STAGE, ComboPart.PARALLEL_CIRCUIT]
## Zahl der Patches bzw. Firmwares je Wahl.
const FIRMWARE_OFFERS := 3
## Bis zu dieser Etappe gibt es eine Expansion (eine je Etappe bis zum Höchstbesitz).
const EXPANSION_STAGES := ExpansionRig.MAX_OWNED
## Diese Etappe bietet einen Patch gehobener Seltenheit (ab RARE_PATCH_RARITY) über den Weg der Firmware.
const PATCH_STAGE := EXPANSION_STAGES + 1
const RARE_PATCH_RARITY := Patch.Rarity.RARE
const FIRMWARE_STAGE := PATCH_STAGE + 1

func _roll_rig_offers(rng: RandomNumberGenerator) -> void:
	expansion_offers.clear()
	firmware_offers.clear()
	if not ExpansionRig.ENABLED:
		return
	if stages_won <= EXPANSION_STAGES:
		expansion_offers = rig.offers(expansion_facts(), _rig_rng(rng))
	elif stages_won == PATCH_STAGE:
		firmware_offers = rig.roll_rare_patches(FIRMWARE_OFFERS, RARE_PATCH_RARITY, _rig_rng(rng))
	elif stages_won == FIRMWARE_STAGE:
		firmware_offers = rig.roll_firmware(FIRMWARE_OFFERS, _rig_rng(rng))
	expansions_changed.emit()

## Was der Sieg in Etappe n als Wahl gibt: "expansion", "patch", "firmware" oder "".
static func stage_choice_kind(n: int) -> String:
	if not ExpansionRig.ENABLED or n < 1:
		return ""
	if n <= EXPANSION_STAGES:
		return "expansion"
	if n == PATCH_STAGE:
		return "patch"
	return "firmware" if n == FIRMWARE_STAGE else ""

func take_expansion(expansion_id: String) -> bool:
	if not expansion_offers.has(expansion_id) or rig.add(expansion_id) == null:
		return false
	expansion_offers.clear()
	expansions_changed.emit()
	return true

## Firmware der Wahl stecken; bei voller Expansion muß slot den Patch nennen, der weicht.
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
	if patch == null or not ExpansionRig.ENABLED or not shop_open() or not can_afford(price) or rig.install_error(patch, slot) != "":
		return false
	add_money(-maxi(price, 0))
	rig.install(patch, slot)
	expansions_changed.emit()
	return true

# --- Runde, Etappe, Hand ---

func _begin_rig_round() -> void:
	rig_block = -1
	rig_round_thrown = false
	_round_income_paid = false
	_rig_round_ended = false
	_throw_snapshot = {}
	last_wraparound = {}
	rig_round_begin = {}
	if rig.is_empty():
		rig.begin_round()
		return
	var rng := _rig_rng(null)
	var report := rig.begin_round({"money": money}, rng)
	var credit := int(report["forgiven"]) + int(report["money"])
	if credit != 0:
		add_money(credit)
	if int(report["energy"]) > 0:
		add_energy(int(report["energy"]))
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

## Vor dem ersten Wurf jedes Blocks.
func begin_hand() -> void:
	rig.begin_hand()
	rerolled_eyes = 0
	_roll_call()
	_throw_snapshot = {}

# --- Wurf: Hot-Swap, Plug and Play, Dauerlast ---

## Drehtür: die Augen, die jeder neu geworfene Würfel VOR dem Neuwurf zeigte.
func _count_given_eyes(pit: Dictionary) -> void:
	var defs: Array = pit.get("defs", [])
	var before: Array = pit.get("faces_before", [])
	var ids := charm_ids()
	for slot: int in pit.get("thrown", []):
		var def: DieDefinition = defs[slot] if slot < defs.size() else null
		var face := int(before[slot]) if slot < before.size() else -1
		if def != null and face >= 0 and face < def.faces.size():
			var souls: Array[String] = []
			if def.essence_id != "":
				souls.append(def.essence_id)
			rerolled_eyes += DiceScoring.shown_value(def.faces[face], ids, souls)

## Ein Wurf ist gelandet, VOR der Fumble-Prüfung; er öffnet die Hand. pit: {defs: Array (je Platz), faces_before, faces:
## Array[int] (je Platz, −1 = leer), thrown, kept: Array[int], first_throw: bool,
## order: Array[int], rng}. Bucht die Auslösungen (Geld, Energie, Wachstum, Guthaben der Hand).
## {fires: [{slot, face, value, value_after, base, mult, crit, money, energy, chained}],
##  booking: {money, energy, base, mult, crits, growth: {slot: augen}, carry}}.
func note_throw(pit: Dictionary) -> Dictionary:
	var first := bool(pit.get("first_throw", false))
	hand_open = true
	hand_rerolls = 0 if first else hand_rerolls + 1
	if first:
		rig_block += 1
		rig_round_thrown = true
		_throw_snapshot = {}
	else:
		_throw_snapshot = rig.snapshot()
		_count_given_eyes(pit)
	var fires: Array[Dictionary] = []
	var out := {"fires": fires, "booking": {}}
	if not rig.has(Expansion.HOT_SWAP):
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
	# Ketten (Binärbaum, Schleifenzähler) treffen auch die übrigen liegenden Würfel.
	var firing := slots.duplicate()
	if not chain.is_empty():
		for s in order:
			if (kept.has(s) or thrown.has(s)) and not firing.has(s):
				firing.append(s)
	for s in firing:
		var swapped := slots.has(s)
		var def: DieDefinition = defs[s] if s < defs.size() else null
		var face := int((faces_now if first or kept.has(s) else faces_before)[s]) if s < faces_now.size() else -1
		if def == null or face < 0 or face >= def.faces.size():
			continue
		var repeats := int(swapped) + int(chain.get("extra", {}).get(s, 0)) + int(chain.get("all_again", 0))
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
				"eyes": value, "die": def.get_instance_id(), "swapped": swapped})
			fires.append({"slot": s, "face": face, "value": value, "value_after": def.faces[face], "base": base,
				"mult": mult, "crit": crit, "money": gold, "energy": copper, "chained": k > 0 or not swapped})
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
## Aufrufer Werte, Seiten und gehaltene Würfel wie VOR dem Neuwurf her ; bei fork
## bekommt der Block einen Einsatz dazu; {money, fork, base, mult}. Die Beute bleibt.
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
	hand_rerolls = maxi(0, hand_rerolls - 1)
	if bool(result["fork"]) and chosen_block >= 0 and chosen_block < block_uses.size():
		block_uses[chosen_block] += 1
		stage_changed.emit()
	if int(result["money"]) > 0:
		add_money(int(result["money"]))
	expansions_changed.emit()
	return {"kind": kind, "money": int(result["money"]), "fork": bool(result["fork"]),
		"base": float(result["base"]), "mult": float(result["mult"])}

## Darf der letzte Neuwurf von Hand zurückgenommen werden (Firmware Undo)?
func undo_available() -> bool:
	return not _throw_snapshot.is_empty() and rig.undo_ready()

## Undo von Hand: kostet nichts, die Beute bleibt. Der Aufrufer stellt den Tisch wie vor
## dem Neuwurf her. {} = nicht erlaubt, sonst {kind: "undo", manual: true, money: 0}.
func undo_reroll() -> Dictionary:
	if not undo_available():
		return {}
	rig.restore(_throw_snapshot)
	_throw_snapshot = {}
	hand_rerolls = maxi(0, hand_rerolls - 1)
	rig.use_undo(false)
	expansions_changed.emit()
	return {"kind": "undo", "manual": true, "money": 0}

# --- Nehmen ---

## Würfelt beim Nehmen EINMAL Threading, Rekursion und Dominostein; das Ergebnis reist als
## ctx[DiceScoring.CTX_RIG_PLAN] durch alle gespiegelten Läufe. Parameter und Slots wie
## best_hand (Auswahl). {} ohne Rig und Dominostein, sonst {extra: {slot: n}, chain, threads}.
func roll_hand_chance(key: String, values: Array[int], materials: Array[String], ctx: Dictionary,
		rng: RandomNumberGenerator = null) -> Dictionary:
	if key == DiceScoring.NO_HAND or (DiceScoring.rig_of(ctx) == null and not charm_ids().has(Charm.DOMINO)):
		return {}
	var counts := DiceScoring.firing_counts(key, values, charm_ids(), materials, scoring_parts(), ctx)
	var order: Array = counts["order"]
	rng = _rig_rng(rng)
	var threads := rig.thread_quartz(counts["hits"], rng)
	var retriggers := {}
	for slot in order:
		retriggers[slot] = int(counts["counts"].get(slot, 1)) - 1 + int(threads.get(slot, 0))
	var chain := rig.roll_recursion(retriggers, order, rng)
	var domino := CharmEffects.roll_domino(retriggers, order, charm_ids(), rng)
	var extra := {}
	for slot in order:
		var n := int(threads.get(slot, 0)) + int(chain["extra"].get(slot, 0)) + int(chain["all_again"]) + int(domino.get(slot, 0))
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

## Ansage per Kombinations-Zeile, änderbar bis zum ersten Wurf.
func announce(keys: Array) -> bool:
	if rig_round_thrown or rig.call_needed() == 0:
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
	if not ExpansionRig.ENABLED:
		return out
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
				armed = true
		out.append({"id": e.id, "slots": slots, "armed": armed, "digits": digits, "alarm": alarm})
	return out
