class_name ShopController
extends Control
## Das REGAL der Theke (2026-12-08, Plan docs/plan_laden_theke.md): drei Charm- und vier
## Paket-Wannen in festen Bahnen (Karten, Karten, Würfel, Module), dazu die Tasten
## NACHSCHUB, SPERRE und FERTIG auf dem Gehäuse. Das Fenster malt nichts: es liegt auf dem
## Grundriß der Theke (SecretShopView.layout_rect), MELDET Rechtecke, Schilder und Auskünfte,
## unsichtbare Knöpfe tragen den Klick. Gekauft wird nur, solange die Tore offen sind
## (selling, gestellt von scene_root). Zustands-Mutation ausschließlich über GameRun.

## FERTIG: der Besuch ist vorbei, scene_root zieht die Runde weiter.
signal closed
## Ein Paket-Platz ist gekauft (VOR dem Neuaufbau): scene_root fliegt die Hülle zur Öffnung.
signal shop_pack_purchased(seat: int)
## Das Kleingedruckte hat den Kaufpreis zurückgegeben - gebucht ist er längst.
signal pack_refunded(from_px: Vector2, amount: int)
## Die Auslage hat sich geändert (Auftritt, Nachschub, Kauf) - scene_root stellt die Körper nach.
signal vitrine_changed
## Ein Kauf wurde abgelehnt (zu wenig Geld) - scene_root spielt den Ton.
signal purchase_denied
## Gleich wird der Charm dieses Platzes gebucht: seine Diskette fliegt zum Projektor.
signal charm_purchasing(index: int)

## Die zwei ANKUNFTS-GRADE: STEIGEN = neue Ware kommt unter dem Tor, STEHEN = nichts geschah.
const GRADE_STAND := "stand"
const GRADE_RISE := "rise"

## Gebühr des ersten NACHSCHUBS eines Besuchs: $2, dann $3, $4 ...
const FLIP_FEE_BASE := 2

## Der STELLPLATZ eines Pakets: liegender Kartengrundriß plus Stellluft, mindestens so tief
## wie die breiteste Schale quer; die Diskette liegt auf ihrem Grundriß plus Luft.
const PLACE_ROOM := 1.15
const CASE_ROOM := 1.06
const CHARM_PAD_ROOM := 1.02
## Hinter jeder Mulde steht der Torkasten (Welt), die Ware liegt davor.
const BOX_ROOM := 0.22

const KEYS := ["key_restock", "key_lock", "key_done"]
const LANE_WORDS := {GameRun.LANE_CARDS: "KARTEN", GameRun.LANE_DICE: "WÜRFEL", GameRun.LANE_MODULES: "MODULE"}
const NEON_TEXT := Color(1.35, 1.35, 1.3)
const SOUL_MIN_LUMINANCE := 0.45
const SOUL_LIFT := 0.6
const IDLE_SELLING := "Zeiger auf eine Ware"
const ROUND_TITLE := "RUNDE LÄUFT"
const FIRST_ROUND_LINE := "Das Regal öffnet nach dem Kassieren - dann auch die Fächer unter der Theke."
const ROUND_LINE := "Das Regal öffnet nach dem Kassieren. Unter der Theke wird weiter verkauft."

const MenuSpread := ShopStock.Spread

var run: GameRun:
	set(value):
		if run != null and run.money_changed.is_connected(_on_run_changed):
			run.money_changed.disconnect(_on_run_changed)
		if run != null and run.charms_changed.is_connected(_on_run_changed):
			run.charms_changed.disconnect(_on_run_changed)
		run = value
		# Ein frischer Lauf bekommt einen frischen Laden - auch ohne Sperre.
		sortiment_locked = false
		spread = null
		restocks = 0
		selling = false
		_vitrine_grade = GRADE_STAND
		_mirror()
		if run != null:
			run.money_changed.connect(_on_run_changed)
			run.charms_changed.connect(_on_run_changed)
		refresh()

## Die Tore sind offen: gekauft werden darf (scene_root stellt es nach der Runde).
var selling := false
## Das stehende Regal - es bleibt, bis NACHSCHUB oder der nächste Besuch es ersetzt.
var spread: ShopStock.Spread = null
## Nachschübe dieses Besuchs: daran wächst die Gebühr.
var restocks := 0
## Sortiment-Sperre: solange sie steht, würfelt open() NICHTS neu.
var sortiment_locked := false
## Gemeldete Grundrisse in Display-Pixeln (scene_root).
var data_cell_lie_px := Vector2.ZERO
var dice_case_across_px := 0.0
var charm_disk_px := Vector2.ZERO
## Wett-Ergebnis der geräumten Runde: scene_root setzt es vor open(), das Display zeigt es.
var pending_bet_notice := ""
var bet_notice := ""

# Spiegel des stehenden Regals - Kauf, Schilder und Tests arbeiten dagegen.
var charm_options: Array[Charm] = []
var charm_bought: Array[bool] = []
var packs: Array[Resource] = []
var pack_prices: Array[int] = []
var pack_bought: Array[bool] = []

var charm_buttons: Array[Button] = []
var pack_buttons: Array[Button] = []
var key_buttons := {}
var _vitrine_grade := GRADE_STAND

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

# --- Besuch --------------------------------------------------------------------

## Nach dem Kassieren: das Regal würfelt neu (außer gesperrt), die Tore dürfen auf.
func open() -> void:
	bet_notice = pending_bet_notice
	pending_bet_notice = ""
	restocks = 0
	if not sortiment_locked or spread == null or run.shop_closed():
		spread = ShopStock.roll(run)
	selling = true
	_vitrine_grade = GRADE_RISE
	_show()

## FERTIG - oder die Grube als zweiter Ausgang. Die Tore stellt scene_root.
func close() -> void:
	closed.emit()

## Tore auf (true) oder zu: nur der Wechsel meldet.
func set_selling(on: bool) -> void:
	if selling == on:
		return
	selling = on
	if not on:
		bet_notice = ""
	_vitrine_grade = GRADE_STAND
	_show()

## NACHSCHUB: unverkaufte Ware wird ersetzt, verkaufte Plätze neu bestückt - nur vorwärts.
func restock() -> bool:
	if not restock_allowed():
		if selling:
			purchase_denied.emit()
		return false
	run.add_money(-next_restock_fee())
	run.note_shop_flip()
	restocks += 1
	spread = ShopStock.roll(run)
	_vitrine_grade = GRADE_RISE
	_show()
	return true

func restock_allowed() -> bool:
	return run != null and selling and not run.shop_closed() and run.money >= next_restock_fee()

## Gebühr des nächsten Nachschubs; Wechselgeld, hohe Stufe und Klauseln drehen daran.
func next_restock_fee() -> int:
	if run == null:
		return FLIP_FEE_BASE
	var base := maxi(1, FLIP_FEE_BASE + restocks)
	return maxi(0, roundi(base * run.shop_flip_fee_factor()))

func toggle_lock() -> void:
	sortiment_locked = not sortiment_locked
	_refresh_buttons()

func _show() -> void:
	_mirror()
	_refresh_buttons()
	vitrine_changed.emit()

## Die Spiegel auf das stehende Regal setzen; Preise je Abgleich frisch.
func _mirror() -> void:
	if spread == null:
		charm_options = []
		charm_bought = []
		packs = []
		pack_prices = []
		pack_bought = []
		return
	for i in spread.packs.size():
		spread.pack_prices[i] = ShopStock.pack_price(run, spread.packs[i])
	charm_options = spread.charm_options
	charm_bought = spread.charm_bought
	packs = spread.packs
	pack_prices = spread.pack_prices
	pack_bought = spread.pack_bought

# --- Ankunfts-Grade --------------------------------------------------------------

func vitrine_grade() -> String:
	return _vitrine_grade

static func grade_for(standing: bool) -> String:
	return GRADE_STAND if standing else GRADE_RISE

static func grade_on_stand(grade: String, occupied: bool) -> String:
	return grade if occupied else GRADE_RISE

static func grade_rank(grade: String) -> int:
	return 1 if grade == GRADE_RISE else 0

static func louder_grade(a: String, b: String) -> String:
	return a if grade_rank(a) >= grade_rank(b) else b

# --- Geometrie (Display-Pixel, gemeldet) ------------------------------------------

## Ein Teil der Theke in Display-Pixeln.
func part_px(key: String) -> Rect2:
	var rect := SecretShopView.layout_rect(size, key)
	rect.position += position
	return rect

func unit() -> float:
	return SecretShopView.unit_of(size)

func place_count() -> int:
	return GameRun.SHOP_PACK_PLACES

func places_laid_out() -> bool:
	return size.x > 0.0 and size.y > 0.0

func charm_seats_laid_out() -> bool:
	return places_laid_out()

## Der STELLPLATZ eines Pakets (Display-Pixel), höchstens die Innenmulde der Wanne.
func place_pad_size() -> Vector2:
	var tub := SecretShopView.layout_rect(size, "pack0").size
	var room := tub - Vector2(0.5, 0.5 + BOX_ROOM) * unit()
	if data_cell_lie_px == Vector2.ZERO:
		return room * 0.9
	var card := data_cell_lie_px * PackDrawerView.CASSETTE_SCALE * PLACE_ROOM
	return Vector2(minf(card.x, room.x), minf(maxf(card.y, dice_case_across_px * CASE_ROOM), room.y))

## Die Mitte der Mulde einer Wanne: vor dem Torkasten.
func _tub_seat(tub: Rect2) -> Vector2:
	return tub.get_center() + Vector2(0.0, BOX_ROOM * 0.5 * unit())

## Schild und Wanne eines Paket-Platzes (der Grundriß seines Bauteils).
func place_plate_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for seat in place_count():
		out.append(part_px("pack_sign%d" % seat).merge(part_px("pack%d" % seat)))
	return out

func place_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var pad := place_pad_size()
	for seat in place_count():
		out.append(Rect2(_tub_seat(part_px("pack%d" % seat)) - pad * 0.5, pad))
	return out

func place_anchors() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for rect in place_rects():
		out.append(rect.get_center())
	return out

func place_anchor(seat: int) -> Vector2:
	if seat >= 0 and seat < place_count():
		return _tub_seat(part_px("pack%d" % seat))
	return position + size * 0.5

## Schild und Wanne eines Charm-Platzes.
func charm_plate_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for i in SecretShopView.CHARMS:
		out.append(part_px("charm_sign%d" % i).merge(part_px("charm%d" % i)))
	return out

func charm_pad_size() -> Vector2:
	var tub := SecretShopView.layout_rect(size, "charm0").size
	if charm_disk_px == Vector2.ZERO:
		return tub * 0.75
	return charm_disk_px * CHARM_PAD_ROOM

## Je Charm-Platz der Stellplatz der Diskette (Display-Pixel), index-treu.
func charm_seat_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var pad := charm_pad_size()
	for i in SecretShopView.CHARMS:
		out.append(Rect2(_tub_seat(part_px("charm%d" % i)) - pad * 0.5, pad))
	return out

## Was unter dem Pixel liegt: {kind: "charm"/"pack"/"key", index}; {} = nichts.
func hit_at(pixel: Vector2) -> Dictionary:
	if not places_laid_out():
		return {}
	for i in SecretShopView.CHARMS:
		if part_px("charm_sign%d" % i).merge(part_px("charm%d" % i)).has_point(pixel):
			return {"kind": "charm", "index": i}
	for seat in place_count():
		if part_px("pack_sign%d" % seat).merge(part_px("pack%d" % seat)).has_point(pixel):
			return {"kind": "pack", "index": seat}
	for key: String in KEYS:
		if part_px(key).has_point(pixel):
			return {"kind": "key", "index": KEYS.find(key), "key": key}
	return {}

# --- Stand ----------------------------------------------------------------------

func place_stock() -> Array:
	var out: Array = []
	for seat in place_count():
		out.append(_shown_pack(seat))
	return out

func pack_at(seat: int) -> Resource:
	return packs[seat] if seat >= 0 and seat < packs.size() else null

func _shown_pack(seat: int) -> Resource:
	if seat < 0 or seat >= packs.size() or seat >= pack_bought.size() or pack_bought[seat]:
		return null
	return packs[seat]

func charm_stock() -> Array:
	var out: Array = []
	for i in charm_options.size():
		out.append(null if i < charm_bought.size() and charm_bought[i] else charm_options[i])
	return out

## Das SCHILD eines Paket-Platzes: Bahn links, Preis bzw. Zustand rechts.
func place_sign(seat: int) -> Dictionary:
	var lane: int = GameRun.shop_pack_kind_for(seat)
	var pack := pack_at(seat)
	var word := String(LANE_WORDS.get(lane, ""))
	if pack is Pack:
		word = "SONDER"
	var out := {"word": word, "closed": not selling, "tint": ware_tint(pack) if pack != null else NEON_TEXT}
	if pack == null or seat >= pack_prices.size():
		out["sold"] = true
		return out
	var price := pack_prices[seat]
	var money: int = run.money if run != null else 0
	out.merge({"price": price_text(price), "affordable": money >= price,
		"price_color": CasinoStyle.MONEY if money >= price else CasinoStyle.MONEY.darkened(0.55),
		"sold": seat < pack_bought.size() and pack_bought[seat]}, true)
	return out

## Das SCHILD eines Charm-Platzes: „CHARM“, die Raritätslampe, der Preis.
func charm_sign(index: int) -> Dictionary:
	var out := {"word": "CHARM", "closed": not selling}
	if index < 0 or index >= charm_options.size():
		out["sold"] = true
		return out
	var charm := charm_options[index]
	var price := _charm_price(charm)
	var afford := run.money >= price and not run.charms_full()
	out.merge({"tint": charm.rarity_color(), "lamp": charm.rarity_color(),
		"price": charm_tag_text(index), "affordable": afford,
		"price_color": CasinoStyle.MONEY if afford else CasinoStyle.MONEY.darkened(0.55),
		"sold": index < charm_bought.size() and charm_bought[index]}, true)
	return out

## Das Preisschild eines Charm-Platzes ("gekauft" / "voll" / "gratis" / "$n").
func charm_tag_text(index: int) -> String:
	if index < 0 or index >= charm_options.size():
		return ""
	if index < charm_bought.size() and charm_bought[index]:
		return "gekauft"
	if run.charms_full():
		return "voll"
	var price := _charm_price(charm_options[index])
	return "gratis" if price <= 0 else "$%d" % price

func charm_tag_muted(index: int) -> bool:
	return index < 0 or index >= charm_buttons.size() or charm_buttons[index].disabled

## Sorte groß, Größe und Art klein, dazu die Güte. Rein und prüfbar.
static func sign_words(pack: Resource) -> Dictionary:
	if pack is CardPack:
		var card_pack := pack as CardPack
		return {"word": _sort_word(CardPack.sort_name(card_pack.sort)),
			"line": "%der Karten-Paket" % CardPack.option_count(card_pack.size),
			"grade": CardPackView.SASH_NAMES[card_pack.quality],
			"grade_color": CardPackView.QUALITY_TINTS[card_pack.quality],
			"grade_wide": card_pack.quality >= DicePack.QUALITY_ROYAL}
	if pack is DicePack:
		var dice_pack := pack as DicePack
		var word := "WÜRFEL" if dice_pack.sort == DicePack.SORT_NORMAL \
			else _sort_word(DicePack.sort_name(dice_pack.sort))
		return {"word": word, "line": "%der Würfel-Paket" % dice_pack.size,
			"grade": CardPackView.SASH_NAMES[dice_pack.quality],
			"grade_color": CardPackView.QUALITY_TINTS[dice_pack.quality],
			"grade_wide": dice_pack.quality >= DicePack.QUALITY_ROYAL}
	if pack is ModulePack:
		var module_pack := pack as ModulePack
		return {"word": "MODULE", "line": "%der Modul-Paket" % ModulePack.option_count(module_pack.size),
			"grade": CardPackView.GRADE_SASH_NAMES[module_pack.grade],
			"grade_color": ModulePack.grade_tint(module_pack.grade),
			"grade_wide": module_pack.grade >= 3}
	if pack is Pack:
		return {"word": "SONDER", "line": String((pack as Pack).display_name)}
	return {"word": "", "line": ""}

static func _sort_word(sort_name: String) -> String:
	return sort_name.split("-")[0].to_upper()

# --- Auskunft fürs INFO-DISPLAY ----------------------------------------------------

## Die Auskunft eines Paket-Platzes ({} = leer).
func pack_info(seat: int) -> Dictionary:
	var pack := _shown_pack(seat)
	if pack == null:
		return {}
	var words := sign_words(pack)
	var body := ""
	if pack is CardPack:
		body = "%d Karten zur Wahl · der Glückswürfel sagt, wie viele du nimmst." \
			% CardPack.option_count((pack as CardPack).size)
	elif pack is DicePack:
		body = "%d Würfel · jeder ersetzt einen Würfel deines Vorrats." % (pack as DicePack).size
	elif pack is ModulePack:
		body = "%d Module zur Wahl · der Glückswürfel sagt, wie viele du einbaust." \
			% ModulePack.option_count((pack as ModulePack).size)
	elif pack is Pack:
		body = (pack as Pack).description
	var grade := String(words.get("grade", ""))
	var title := "%s · %s" % [String(words["word"]), String(words["line"])]
	if grade != "" and grade != CardPackView.SASH_NAMES[0]:
		title += " · " + grade
	var price := pack_prices[seat] if seat < pack_prices.size() else 0
	return {"title": title, "body": body, "price": price_text(price),
		"price_color": CasinoStyle.MONEY, "net": null}

## Die Auskunft eines Charm-Platzes ({} = leer).
func charm_info(index: int) -> Dictionary:
	var stock := charm_stock()
	if index < 0 or index >= stock.size() or stock[index] == null:
		return {}
	var charm: Charm = stock[index]
	return {"title": charm.display_name, "body": charm.description,
		"price": charm_tag_text(index), "price_color": CasinoStyle.MONEY, "net": null}

## Die Auskunft einer Taste.
func key_info(key: String) -> Dictionary:
	var state := key_state(key)
	match key:
		"key_restock":
			return {"title": "NACHSCHUB · " + String(state["price"]),
				"body": "Ersetzt die ganze Ware im Regal und füllt verkaufte Plätze. Jeder weitere kostet $1 mehr."}
		"key_lock":
			return {"title": "SORTIMENT-SPERRE",
				"body": "Gesperrt würfelt der nächste Besuch nichts neu - das Regal wartet auf dich."}
		"key_done":
			return {"title": "FERTIG", "body": "Die Tore schließen nach der Unterschrift; weiter geht es in der Grube."}
	return {}

## Die Ruhe-Auskunft: Laden offen (samt Wett-Ergebnis) oder Runde läuft.
func idle_info() -> Dictionary:
	if not selling:
		return {"title": ROUND_TITLE,
			"sub": FIRST_ROUND_LINE if run != null and run.round_number <= 1 else ROUND_LINE}
	return {"title": SecretShopView.IDLE_TITLE, "sub": bet_notice if bet_notice != "" else IDLE_SELLING}

## Stand einer Taste: Aufschrift, Preis, bedienbar, leuchtend.
func key_state(key: String) -> Dictionary:
	match key:
		"key_restock":
			return {"text": "NACHSCHUB", "price": "$%d" % next_restock_fee() if selling else "gesperrt",
				"enabled": restock_allowed(), "lit": selling}
		"key_lock":
			return {"text": "GESPERRT" if sortiment_locked else "SPERRE", "price": "",
				"enabled": run != null, "lit": sortiment_locked}
		"key_done":
			return {"text": "FERTIG", "price": "", "enabled": selling, "lit": selling}
	return {}

# --- Knöpfe ----------------------------------------------------------------------

func refresh() -> void:
	if not places_laid_out():
		return
	if charm_buttons.is_empty():
		for i in SecretShopView.CHARMS:
			var button := CasinoStyle.ghost_button(self, "Charm%d" % i)
			button.pressed.connect(buy_charm.bind(i))
			button.set_meta(&"sfx_silent", true)
			charm_buttons.append(button)
		for seat in place_count():
			var button := CasinoStyle.ghost_button(self, "Paket%d" % seat)
			button.pressed.connect(buy_pack.bind(seat))
			button.set_meta(&"sfx_silent", true)
			pack_buttons.append(button)
		for key: String in KEYS:
			var button := CasinoStyle.ghost_button(self, key)
			button.pressed.connect(press_key.bind(key))
			key_buttons[key] = button
	for i in charm_buttons.size():
		_fit(charm_buttons[i], charm_plate_rects()[i])
	for seat in pack_buttons.size():
		_fit(pack_buttons[seat], place_plate_rects()[seat])
	for key: String in key_buttons:
		_fit(key_buttons[key], part_px(key))
	_refresh_buttons()

func _fit(button: Button, display_rect: Rect2) -> void:
	button.position = display_rect.position - position
	button.size = display_rect.size

func _refresh_buttons() -> void:
	if charm_buttons.is_empty() or run == null:
		return
	for i in charm_buttons.size():
		var free := i < charm_options.size() and not charm_bought[i]
		charm_buttons[i].disabled = not selling or not free or run.charms_full() \
			or run.money < _charm_price(charm_options[i])
	for seat in pack_buttons.size():
		pack_buttons[seat].disabled = not selling or _shown_pack(seat) == null
	for key: String in key_buttons:
		(key_buttons[key] as Button).disabled = not bool(key_state(key).get("enabled", false))

func press_key(key: String) -> void:
	match key:
		"key_restock":
			restock()
		"key_lock":
			toggle_lock()
		"key_done":
			if selling:
				close()

func _on_run_changed(_value: Variant = null) -> void:
	_mirror()
	_refresh_buttons()

# --- Käufe ----------------------------------------------------------------------

static func price_text(price: int) -> String:
	return "$%d" % price

static func price_tint(price: int, money: int) -> Color:
	return CasinoStyle.MONEY if money >= price else CasinoStyle.RED

func _charm_price(charm: Charm) -> int:
	return ShopStock.charm_price(run, charm)

## Der EINE Kaufweg eines Paket-Platzes: Pakete buchen Preis und Öffnung zugleich, die
## Sonder-Karte geht versiegelt ins Magazin.
func buy_pack(seat: int) -> void:
	var pack := _shown_pack(seat)
	if pack == null or run == null or not selling:
		return
	var price := pack_prices[seat]
	if run.money < price:
		purchase_denied.emit()
		return
	var refund := 0
	if pack is Pack:
		refund = run.purchase_pack(pack as Pack, price)
	else:
		var bought := false
		if pack is CardPack:
			bought = run.purchase_card_pack(pack as CardPack, price) != null
		elif pack is DicePack:
			bought = run.purchase_dice_pack(pack as DicePack, price) != null
		elif pack is ModulePack:
			bought = not run.purchase_module_pack(pack as ModulePack, price).is_empty()
		if not bought:
			return
		refund = run.last_card_pack_refund
	pack_bought[seat] = true
	shop_pack_purchased.emit(seat)
	if refund > 0:
		pack_refunded.emit(place_anchor(seat), refund)
	_vitrine_grade = GRADE_STAND
	_show()

## Kauft den Charm eines Platzes (je einmal).
func buy_charm(index: int) -> void:
	if run == null or not selling or index < 0 or index >= charm_options.size():
		return
	var charm := charm_options[index]
	if charm_bought[index] or run.charms_full():
		return
	var price := _charm_price(charm)
	if run.money < price:
		purchase_denied.emit()
		return
	var was_free := run.charm_is_free()
	charm_purchasing.emit(index)
	run.purchase_charm(charm, price)
	if was_free:
		run.consume_free_charm()
	charm_bought[index] = true
	_vitrine_grade = GRADE_STAND
	_show()

## Die Namensfarbe eines Pakets: Sorte bzw. Stufe.
static func ware_tint(item: Object) -> Color:
	if item is ModulePack:
		return ModulePack.TINT
	if item is DicePack:
		return PackDrawerView.dice_pack_tint((item as DicePack).sort)
	if item is CardPack:
		return PackDrawerView.card_pack_tint((item as CardPack).sort)
	if item is Pack:
		return PackDrawerView.pack_tint(item as Pack)
	return NEON_TEXT

## Der Ton einer Seelen-Zeile; ein dunkler Ton wird auf ein lesbares Maß gehoben.
static func soul_tint(essence_id: String) -> Color:
	var glow := Essence.glow_for(essence_id)
	if glow.get_luminance() >= SOUL_MIN_LUMINANCE:
		return glow
	return glow.lerp(Color(1, 1, 1), SOUL_LIFT)

## Wie hoch eine umbrechende Zeile WIRKLICH steht (Schrifthöhe plus Zeilenabstand je Zeile).
static func wrapped_height(font: Font, text: String, width: float, px: int,
		spacing: int) -> float:
	if font == null:
		return 0.0
	return float(WorkshopView.text_block_lines(font, text, width, px)) \
		* (font.get_height(px) + float(spacing))
