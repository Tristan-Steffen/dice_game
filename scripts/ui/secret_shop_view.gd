class_name SecretShopView
extends Control
## Die THEKE des Ladens (2026-12-08, Plan docs/plan_laden_theke.md): EIN Bauteil aus Gehäuse
## mit INFO-DISPLAY und Tasten, dem REGAL (drei Charm-Wannen, das PATCH-FELD, vier Paket-Wannen, Geld) und
## UNTER DER THEKE drei SCHUBFÄCHERN des Schwarzmarkts, das rechte, der TRESOR, öffnet mit dem ersten geschafften Viertel (Energie). Dieses Fenster ist die EINE
## Quelle des Grundrisses (PARTS) und führt die Schubfächer; das Regal führt ShopController
## auf denselben Teilen. Gemalt wird nichts: unsichtbare Knöpfe tragen den Klick, den Körper
## (SecretShopBody, ShopPlaceBody) stellt scene_root. Gebucht wird ausschließlich über GameRun.

## Energie ist geflossen (Kauf oder Neuwurf) - erst gebucht, dann gemeldet.
signal energy_spent(amount: int)
## Eine Karte ist gekauft: sie liegt schon im Lager.
signal goods_purchased(uids: Array[int])
## Ein Essenz-Paket ist gekauft: es ist schon geöffnet, die Wahl wartet in pending_pack_choices.
signal soul_pack_purchased(choice: PackChoice)
## Ein Modul ist gekauft: es wartet in pending_parts.
signal part_purchased(part: ComboPart)
## Eine Powerbank ist gekauft (Display-Pixel des Fachs).
signal powerbank_purchased(from_px: Vector2)
## Kauf oder Neuwurf wurde abgelehnt (Energie oder Platz fehlt) - scene_root spielt den Ton.
signal purchase_denied
## Gleich wird Fach index gebucht - vor charm_buying/projector_buying.
signal offer_buying(index: int)
## Gleich wird der Charm gebucht: seine Diskette fliegt zum Projektor.
signal charm_buying
## Alle Projektoren sind belegt: scene_root fragt, welcher Charm weicht, dann bucht swap_charm.
signal charm_swap_requested(index: int)
## Gleich wird der Projektor gebucht: sein Körper fliegt an den Port.
signal projector_buying

const BAYS := GameRun.SECRET_BAYS_MAX
const CHARMS := GameRun.SHOP_CHARM_SLOTS
const PACKS := 4
const PATCHES := ShopStock.PATCH_FIELD
## Der Grundriß in Stations-Einheiten (= Welt bei unit() = Pixel je Welt).
const UNITS := Vector2(29.2, 32.0)
## Innenmaß eines Fachs: der größte Körper (Projektor samt Kabel) liegt ganz darin.
const BAY_INNER := Vector2(8.7, 7.5)
## Die Teile als (Mitte x, Mitte y, Breite, Höhe) in Stations-Einheiten, y Bild-OBEN, von
## hinten nach vorn: Gehäuse (Display, Tasten), Charm-Wannen und ihre Schilder davor, rechts daneben
## das PATCH-FELD (EINE Wanne, davor ein hohes Schild mit Wirkung), Paket-Wannen und ihre Schilder davor,
## Thekenleiste (Gravur „label<i>“, Kontakte), je Fach Schale und Nase (ausgefahren gemessen) samt Neuwurf-Taste.
## Die Charm-Wannen sind so schmal, wie der Projektor (6,87) es erlaubt: der Rest trägt das Patch-Feld.
const PARTS := {
	"housing": Rect2(0.0, 13.5, 29.2, 5.0),
	"info": Rect2(-4.15, 13.5, 18.9, 4.2),
	"key_restock": Rect2(9.6, 14.5, 7.6, 1.9),
	"key_lock": Rect2(7.75, 12.4, 3.7, 1.7),
	"key_done": Rect2(11.6, 12.4, 3.7, 1.7),
	"charm_sign0": Rect2(-10.25, 1.7, 7.3, 1.4),
	"charm_sign1": Rect2(-2.7, 1.7, 7.3, 1.4),
	"charm_sign2": Rect2(4.85, 1.7, 7.3, 1.4),
	"charm0": Rect2(-10.25, 6.5, 7.3, 8.2),
	"charm1": Rect2(-2.7, 6.5, 7.3, 8.2),
	"charm2": Rect2(4.85, 6.5, 7.3, 8.2),
	"patch0": Rect2(11.35, 8.2, 5.1, 4.8),
	"patch_sign0": Rect2(11.35, 3.4, 5.1, 4.8),
	"pack_sign0": Rect2(-10.35, -4.8, 6.5, 1.4),
	"pack_sign1": Rect2(-3.45, -4.8, 6.5, 1.4),
	"pack_sign2": Rect2(3.45, -4.8, 6.5, 1.4),
	"pack_sign3": Rect2(10.35, -4.8, 6.5, 1.4),
	"pack0": Rect2(-10.35, -1.8, 6.5, 4.6),
	"pack1": Rect2(-3.45, -1.8, 6.5, 4.6),
	"pack2": Rect2(3.45, -1.8, 6.5, 4.6),
	"pack3": Rect2(10.35, -1.8, 6.5, 4.6),
	"leiste": Rect2(0.0, -6.4, 29.2, 1.2),
	"label0": Rect2(-9.4, -6.4, 7.0, 0.8),
	"label1": Rect2(0.0, -6.4, 7.0, 0.8),
	"label2": Rect2(9.4, -6.4, 7.0, 0.8),
	# Rechts auf der Thekenleiste: dort mündet die Hub-Ader.
	"contacts": Rect2(14.15, -6.4, 0.9, 0.7),
	"bay0": Rect2(-9.4, -11.0, 9.2, 8.0),
	"bay1": Rect2(0.0, -11.0, 9.2, 8.0),
	"bay2": Rect2(9.4, -11.0, 9.2, 8.0),
	"nose0": Rect2(-9.4, -15.5, 9.2, 1.0),
	"nose1": Rect2(0.0, -15.5, 9.2, 1.0),
	"nose2": Rect2(9.4, -15.5, 9.2, 1.0),
	"reroll0": Rect2(-6.25, -15.5, 2.4, 0.76),
	"reroll1": Rect2(3.15, -15.5, 2.4, 0.76),
	"reroll2": Rect2(12.55, -15.5, 2.4, 0.76),
}

## Die Teile, solange die Expansions geparkt sind: das Patch-Feld ist fort, vier Charm-Wannen teilen sich die Reihe.
const PARKED_PARTS := {
	"charm_sign0": Rect2(-10.95, 1.7, 7.2, 1.4),
	"charm_sign1": Rect2(-3.65, 1.7, 7.2, 1.4),
	"charm_sign2": Rect2(3.65, 1.7, 7.2, 1.4),
	"charm_sign3": Rect2(10.95, 1.7, 7.2, 1.4),
	"charm0": Rect2(-10.95, 6.5, 7.2, 8.2),
	"charm1": Rect2(-3.65, 6.5, 7.2, 8.2),
	"charm2": Rect2(3.65, 6.5, 7.2, 8.2),
	"charm3": Rect2(10.95, 6.5, 7.2, 8.2),
}
const PATCH_PARTS: Array[String] = ["patch0", "patch_sign0"]

## Rand um die Neuwurf-Taste, der noch neu würfelt statt zu kaufen (Einheiten; Breite, Tiefe).
const REROLL_PAD := Vector2(0.3, 0.15)

const STATE_AFFORD := "bezahlbar"
const STATE_DEAR := "zu teuer"
const STATE_BLOCKED := "voll"
const STATE_SOLD := "verkauft"
const STATE_EMPTY := "leer"
const EMPTY_NAME := "— — —"
const HELD_NAME := "ETAPPE LÄUFT"
const VAULT_NAME := "NACH DEM 1. VIERTEL"
const SOLD_NAME := "VERKAUFT"
const IDLE_TITLE := "LADEN"

var run: GameRun:
	set(value):
		if run != null:
			if run.secret_stock_changed.is_connected(_on_run_changed):
				run.secret_stock_changed.disconnect(_on_run_changed)
			if run.energy_changed.is_connected(_on_energy_changed):
				run.energy_changed.disconnect(_on_energy_changed)
			if run.charms_changed.is_connected(_on_run_changed):
				run.charms_changed.disconnect(_on_run_changed)
		run = value
		if run != null:
			run.secret_stock_changed.connect(_on_run_changed)
			run.energy_changed.connect(_on_energy_changed)
			run.charms_changed.connect(_on_run_changed)
		refresh()

## Je Fach ein unsichtbarer Knopf über Schale und Nase und einer über seiner Neuwurf-Taste.
## Die Fächer bleiben eingefahren und verkaufen nichts (von außen; in der Etappe ohnehin, siehe closed).
var held_back := false:
	set(value):
		if held_back == value:
			return
		held_back = value
		_refresh_buttons()  # der Ladenbeginn selbst meldet am Lauf nichts
## Das Bearbeitungs-Fenster (setzt scene_root): nur darin verkauft sich ein Modul bei vollen
## Steckplätzen, denn es verdrängt dann ein gestecktes.
var parts_editable := false
var bay_buttons: Array[Button] = []
var reroll_buttons: Array[Button] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## Pixel je Stations-Einheit (die knappere Achse gewinnt).
func unit() -> float:
	return unit_of(size)

static func unit_of(area: Vector2) -> float:
	return minf(area.x / UNITS.x, area.y / UNITS.y)

## Der gültige Grundriß: mit Expansions samt Patch-Feld, ohne sie mit dem vierten Charm.
static func parts() -> Dictionary:
	if ExpansionRig.ENABLED:
		return PARTS
	if _parked.is_empty():
		_parked = PARTS.merged(PARKED_PARTS, true)
		for key in PATCH_PARTS:
			_parked.erase(key)
	return _parked

static var _parked := {}

static func charm_seats() -> int:
	return CHARMS if ExpansionRig.ENABLED else CHARMS + GameRun.SHOP_PATCH_SEAT_CHARMS

static func patch_seats() -> int:
	return PATCHES if ExpansionRig.ENABLED else 0

## Während einer Etappe ist der Schwarzmarkt zu.
func closed() -> bool:
	return held_back or run == null or not run.shop_open()

## Ein Teil in eigenen Pixeln.
func part_rect(key: String) -> Rect2:
	return layout_rect(size, key)

## Ein Teil in den Pixeln eines Fensters der Größe area - dieselbe Rechnung für Regal und Fächer.
static func layout_rect(area: Vector2, key: String) -> Rect2:
	var part: Rect2 = parts().get(key, Rect2())  # geparkte Teile haben keinen Platz
	var k := unit_of(area)
	var mid := area * 0.5 + Vector2(part.position.x, -part.position.y) * k
	return Rect2(mid - part.size * k * 0.5, part.size * k)

func bay_rect(i: int) -> Rect2:
	return part_rect("bay%d" % clampi(i, 0, BAYS - 1))

func nose_rect(i: int) -> Rect2:
	return part_rect("nose%d" % clampi(i, 0, BAYS - 1))

func info_rect() -> Rect2:
	return part_rect("info")

## Die Neuwurf-Taste fährt mit der Nase: eingefahren steht sie eine Fachtiefe weiter oben.
func reroll_rect(i: int) -> Rect2:
	var rect := part_rect("reroll%d" % clampi(i, 0, BAYS - 1))
	if not bay_open(i):
		rect.position.y -= bay_rect(i).size.y
	return rect

## Die Neuwurf-Taste samt Rand: dort würfelt der Klick neu, auch über der Nase.
func reroll_hit_rect(i: int) -> Rect2:
	var pad := REROLL_PAD * unit()
	return reroll_rect(i).grow_individual(pad.x, pad.y, pad.x, pad.y)

## Schale und Nase eines Fachs: dort kauft der Klick, dort fragt der Zeiger.
func bay_hit_rect(i: int) -> Rect2:
	return bay_rect(i).merge(nose_rect(i))

## Alle Teile in eigenen Pixeln.
func layout() -> Dictionary:
	var out := {}
	for key: String in parts():
		out[key] = part_rect(key)
	return out

## Das Fach unter einem eigenen Pixel (-1 = keins; nur offene Fächer zählen).
func bay_at(local_px: Vector2) -> int:
	for i in BAYS:
		if bay_open(i) and bay_hit_rect(i).has_point(local_px):
			return i
	return -1

func refresh() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	_build_buttons()
	_refresh_buttons()

# --- Zustand je Fach (reine Daten) ----------------------------------------------------

## Ob Fach i ausgefahren steht: es trägt eine unverkaufte Ware.
func bay_open(i: int) -> bool:
	return not closed() and i >= 0 and i < run.secret_stock.size() \
		and not bool(run.secret_stock[i][GameRun.OFFER_SOLD])

func offer_at(i: int) -> Dictionary:
	if run == null or i < 0 or i >= run.secret_stock.size():
		return {}
	return run.secret_stock[i]

## Name, Preis und Zustand eines Fachs - was das Schild, die Nase und die Leiste tragen.
func bay_state(i: int) -> Dictionary:
	var offer := offer_at(i)
	if run != null and i >= run.secret_bays():
		return {"kind": "", "item": null, "name": VAULT_NAME, "price": "", "state": STATE_EMPTY,
			"open": false, "sealed": true}
	if closed():
		return {"kind": "", "item": null, "name": HELD_NAME, "price": "", "state": STATE_EMPTY,
			"open": false}
	if offer.is_empty():
		return {"kind": "", "item": null, "name": EMPTY_NAME, "price": "", "state": STATE_EMPTY,
			"open": false}
	var sold := bool(offer[GameRun.OFFER_SOLD])
	var price := run.secret_offer_price(offer)
	var state := STATE_SOLD if sold else (STATE_BLOCKED if _offer_blocked(offer)
		else (STATE_AFFORD if run.energy >= price else STATE_DEAR))
	return {"kind": String(offer[GameRun.OFFER_KIND]), "item": offer[GameRun.OFFER_ITEM],
		"name": SOLD_NAME if sold else ware_name(offer), "price": "" if sold else str(price),
		"state": state, "open": not sold}

## Der Name einer Ware auf ihrem Schild.
static func ware_name(offer: Dictionary) -> String:
	var item: Variant = offer.get(GameRun.OFFER_ITEM)
	match String(offer.get(GameRun.OFFER_KIND, "")):
		GameRun.KIND_CHARM:
			return (item as Charm).display_name
		GameRun.KIND_SOUL_PACK:
			return (item as CardPack).display_name
		GameRun.KIND_PART:
			return (item as ComboPart).display_name
		GameRun.KIND_PROJECTOR:
			return "Projektor"
		GameRun.KIND_POWERBANK:
			return "Powerbank"
	return (item as Pack).display_name if item is Pack else ""

## Die Kurzform des vollen Lagers auf der Nase.
static func blocked_tag(kind: String) -> String:
	match kind:
		GameRun.KIND_CHARM:
			return "PORTS VOLL"
		GameRun.KIND_PROJECTOR:
			return "KEIN PORT"
		GameRun.KIND_POWERBANK:
			return "SPEICHER VOLL"
		GameRun.KIND_PART:
			return "STECKPLÄTZE VOLL"
	return "LAGER VOLL"

## Preis und Zustand der Neuwurf-Taste von Fach i.
func reroll_state(i: int) -> Dictionary:
	if closed() or i < 0 or i >= run.secret_stock.size():
		return {"price": "", "afford": false}
	var cost := run.secret_reroll_cost()
	return {"price": str(cost), "afford": run.energy >= cost}

## Die Kurzzeilen der Sonderposten: das Display wird aus der Ferne gelesen.
const SHORT_LINES := {
	Engraving.POINTER: "Kopiert eine Seite auf ihre Nachbarin",
}

const PART_FULL_NOTE := "Alles voll: eines geht verloren"
const PART_LOCKED_NOTE := "Alle Plätze voll bis zum Laden"

## Die Auskunft eines Fachs für das INFO-DISPLAY ({} = keine Ware).
func bay_info(i: int) -> Dictionary:
	var offer := offer_at(i)
	if offer.is_empty() or bool(offer[GameRun.OFFER_SOLD]):
		return {}
	var data := {"title": ware_name(offer), "body": "", "net": null}
	match String(offer[GameRun.OFFER_KIND]):
		GameRun.KIND_CHARM:
			data["body"] = PathText.charm_hover(offer[GameRun.OFFER_ITEM])
			if run.charms_full():
				data["body"] += "\n" + ShopController.SWAP_HINT
		GameRun.KIND_SOUL_PACK:
			data["body"] = CardPack.info_body(offer[GameRun.OFFER_ITEM] as CardPack)
		GameRun.KIND_PART:
			var part: ComboPart = offer[GameRun.OFFER_ITEM]
			var note := "" if run.can_place(part) else (PART_FULL_NOTE if parts_editable else PART_LOCKED_NOTE)
			data["card"] = ModuleCardView.data_of(part, 0, note, CasinoStyle.RED if note != "" else ModuleCardView.INK)
		GameRun.KIND_PROJECTOR:
			data["body"] = "+1 Charm-Platz"
		GameRun.KIND_POWERBANK:
			data["body"] = "+%d ⚡ Speicher" % GameRun.ENERGY_ROW
			data["title_color"] = Pack.rarity_color(GameRun.POWERBANK_RARITY)
		GameRun.KIND_CATALYST:
			data["body"] = Pack.catalyst_effect((offer[GameRun.OFFER_ITEM] as Pack).catalyst_id)
		_:
			var card: Pack = offer[GameRun.OFFER_ITEM]
			var engraving := card.fixed_engraving
			var parts: Array[String] = [String(SHORT_LINES.get(engraving.id, engraving.description))]
			parts.append(Pack.stamp_line(card) if card.stamp != null else Pack.charge_text(card))
			data["body"] = " · ".join(parts)
	return data

## Ob ein Platz an einem vollen Lager hängt (buy_secret_offer prüft dasselbe).
func _offer_blocked(offer: Dictionary) -> bool:
	if run == null:
		return false
	match String(offer[GameRun.OFFER_KIND]):
		GameRun.KIND_CHARM:
			return run.charms_full() and not run.can_swap_charm(0, 0)
		GameRun.KIND_PART:
			return run.secret_part_blocked(offer, parts_editable)
		GameRun.KIND_PROJECTOR:
			return run.projectors >= GameRun.MAX_PROJECTORS
		GameRun.KIND_POWERBANK:
			return run.powerbank_price() < 0
	return run.secret_offer_store_blocked(offer)

# --- Knöpfe -----------------------------------------------------------------------------

func _build_buttons() -> void:
	if bay_buttons.is_empty():
		for i in BAYS:
			var button := CasinoStyle.ghost_button(self, "Fach%d" % i)
			button.pressed.connect(_on_offer_pressed.bind(i))
			bay_buttons.append(button)
		# Nach den Fächern gebaut: die Taste liegt über ihrer Nase und fängt den Klick.
		for i in BAYS:
			var key := CasinoStyle.ghost_button(self, "Neuwurf%d" % i)
			key.pressed.connect(_on_reroll_pressed.bind(i))
			reroll_buttons.append(key)
	for i in BAYS:
		var rect := bay_hit_rect(i)
		bay_buttons[i].position = rect.position
		bay_buttons[i].size = rect.size
		_place_reroll_button(i)

func _refresh_buttons() -> void:
	if bay_buttons.is_empty() or run == null:
		return
	for i in BAYS:
		# Taub nur ohne Ware: was an Energie oder Platz scheitert, meldet purchase_denied.
		bay_buttons[i].disabled = not bay_open(i)
		reroll_buttons[i].disabled = closed() or i >= run.secret_stock.size()
		_place_reroll_button(i)

func _place_reroll_button(i: int) -> void:
	var rect := reroll_hit_rect(i)
	reroll_buttons[i].position = rect.position
	reroll_buttons[i].size = rect.size

# --- Käufe ------------------------------------------------------------------------------

## Der Griff ins Fach kauft.
func buy_offer(index: int) -> void:
	_on_offer_pressed(index)

## Darf der eigene Charm auf Platz owned für den in Fach index weichen?
func can_swap(index: int, owned: int) -> bool:
	return not closed() and run.can_swap_secret_charm(index, owned)

## Bucht den TAUSCH: der eigene Charm auf Platz owned weicht, der des Fachs kommt.
func swap_charm(index: int, owned: int) -> bool:
	if not can_swap(index, owned):
		purchase_denied.emit()
		return false
	_buy(index, owned)
	return true

func _on_offer_pressed(index: int) -> void:
	if not closed() and run.charms_full() and run.can_swap_secret_charm(index, 0):
		charm_swap_requested.emit(index)
		return
	_buy(index)

func _buy(index: int, leaves := -1) -> void:
	if closed() or index < 0 or index >= run.secret_stock.size():
		return
	var offer := run.secret_stock[index]
	var price := run.secret_offer_price(offer)
	var stocked := run.owned_packs.size()
	var choices := run.pending_pack_choices.size()
	var parts_waiting := run.pending_parts.size()
	# Dieselben Bremsen wie die Buchung - erst dann gibt das Fach seine Ware ab.
	if not bool(offer[GameRun.OFFER_SOLD]) and run.energy >= price and not _offer_blocked(offer):
		offer_buying.emit(index)
		if offer[GameRun.OFFER_KIND] == GameRun.KIND_CHARM:
			charm_buying.emit()
		elif offer[GameRun.OFFER_KIND] == GameRun.KIND_PROJECTOR:
			projector_buying.emit()
	var powerbank: bool = offer[GameRun.OFFER_KIND] == GameRun.KIND_POWERBANK
	if not run.buy_secret_offer(index, parts_editable, leaves):
		purchase_denied.emit()
		return
	energy_spent.emit(price)
	if powerbank:
		powerbank_purchased.emit(position + bay_rect(index).get_center())
	if run.owned_packs.size() > stocked:
		var uids: Array[int] = []
		for i in range(stocked, run.owned_packs.size()):
			uids.append(run.owned_packs[i].pack_uid)
		goods_purchased.emit(uids)
	elif run.pending_pack_choices.size() > choices:
		soul_pack_purchased.emit(run.pending_pack_choices.back())
	elif run.pending_parts.size() > parts_waiting:
		part_purchased.emit(run.pending_parts.back())

## Der Neuwurf EINES Fachs - auch ein verkauftes wird so neu bestückt.
func reroll_offer(index: int) -> void:
	_on_reroll_pressed(index)

func _on_reroll_pressed(index: int) -> void:
	if closed():
		return
	var cost := run.secret_reroll_cost()
	if run.reroll_secret_offer(index):
		energy_spent.emit(cost)
	else:
		purchase_denied.emit()

func _on_run_changed() -> void:
	_refresh_buttons()

func _on_energy_changed(_value: int) -> void:
	_refresh_buttons()
