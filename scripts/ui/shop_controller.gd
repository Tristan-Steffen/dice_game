class_name ShopController
extends Control
## Das REGAL der Theke (2026-12-08, Plan docs/plan_laden_theke.md): vier Charm- und vier
## Paket-Wannen in festen Bahnen (Zahlen, Material, Essenzen, Module); mit Expansions
## (ExpansionRig.ENABLED) weicht der vierte Charm dem PATCH-FELD. Dazu die Tasten
## NACHSCHUB, SPERRE und FERTIG auf dem Gehäuse. Das Fenster malt nichts: es liegt auf dem
## Grundriß der Theke (SecretShopView.layout_rect), MELDET Rechtecke, Schilder und Auskünfte,
## unsichtbare Knöpfe tragen den Klick. Gekauft wird nur, solange die Tore offen sind
## (selling, gestellt von scene_root). Zustands-Mutation ausschließlich über GameRun.

## FERTIG: scene_root fährt weiter, der Laden bleibt offen.
signal closed
## Ein Paket-Platz ist gekauft (VOR dem Neuaufbau): scene_root fliegt die Hülle zur Öffnung.
signal shop_pack_purchased(seat: int)
## Die Auslage hat sich geändert (Auftritt, Nachschub, Kauf) - scene_root stellt die Körper nach.
signal vitrine_changed
## Ein Kauf wurde abgelehnt (zu wenig Geld) - scene_root spielt den Ton.
signal purchase_denied
## Gleich wird der Charm dieses Platzes gebucht: seine Diskette fliegt zum Projektor.
signal charm_purchasing(index: int)
## Alle Projektoren sind belegt: scene_root fragt, welcher Charm weicht, dann bucht swap_charm.
signal charm_swap_requested(index: int)
## Ein Patch wurde angeklickt: scene_root fragt bei voller Expansion den Platz, dann bucht buy_patch.
signal patch_pressed(index: int)

## Die zwei ANKUNFTS-GRADE: STEIGEN = neue Ware kommt unter dem Tor, STEHEN = nichts geschah.
const GRADE_STAND := "stand"
const GRADE_RISE := "rise"

## Die ersten Nachschübe eines Besuchs sind frei (GameRun.free_restocks), danach $4, $5, $6 ... (geschätzt, ungemessen).
const FLIP_FEE_BASE := 4
const FREE_TEXT := "GRATIS"

## Der STELLPLATZ eines Pakets: liegender Kartengrundriß plus Stellluft, mindestens so tief
## wie die breiteste Schale quer; die Diskette liegt auf ihrem Grundriß plus Luft.
const PLACE_ROOM := 1.15
const CASE_ROOM := 1.06
const CHARM_PAD_ROOM := 1.02
## Hinter jeder Mulde steht der Torkasten (Welt), die Ware liegt davor.
const BOX_ROOM := 0.22

const KEYS := ["key_restock", "key_lock", "key_done"]
const LANE_WORDS := {GameRun.LANE_NUMBERS: "ZAHLEN", GameRun.LANE_EXTRA: "MATERIAL", GameRun.LANE_SOULS: "ESSENZEN", GameRun.LANE_MODULES: "MODULE"}
const NEON_TEXT := Color(1.35, 1.35, 1.3)
const SOUL_MIN_LUMINANCE := 0.45
const SOUL_LIFT := 0.6
const IDLE_SELLING := "Zeiger auf eine Ware"
const CHARM_WORD := "CHARM"
const PATCH_WORD := "PATCH"
const WAY_WORD := "AUSBAU"
## Der Platz eines Ausbaus, dessen Charm fort ist oder schon einen trägt.
const LAPSED_TEXT := "LEER"
## Der Platz einer Ware, die der Spieler für den Lauf ausgeschlossen hat.
const IGNORED_TEXT := "IGNORIERT"
const IGNORE_HINT := "Mittelklick ignoriert sie für den ganzen Lauf."
const IGNORED_BODY := "Liegt in diesem Lauf nicht mehr aus. Mittelklick nimmt das zurück, bis zum nächsten Nachschub oder Besuch."
const HOLD_HINT := "Rechtsklick sperrt sie für später."
const HELD_HINT := "Gesperrt: bleibt bis zum Kauf liegen. Rechtsklick gibt sie frei."
const SWAP_HINT := "Projektoren voll: ein Charm weicht für seinen Verkaufswert."
## Was eine Ladenstufe freischaltet (erster Besuch danach).
const TIER_NEWS := {
	GameRun.SHOP_SPECIAL_TIER: "Sonder-Stempel auch einzeln im Regal",
	GameRun.TIER_CHEAP_FLIP: "Nachschub zum halben Preis",
}
const VAULT_NEWS := "der Tresor im Schwarzmarkt ist offen"
const NO_EXPANSION_TEXT := "KEINE EXPANSION"
const PATCH_IDLE_BODY := "Patches gibt es erst mit der ersten Expansion: sie kommt nach der ersten gewonnenen Etappe."
## Die Mulde eines Patches: die Kachel samt Luft (Welt).
const PATCH_PAD_ROOM := Vector2(0.15, 0.12)
const CLOSED_TITLE := "ETAPPE LÄUFT"
const CLOSED_LINE := "Regal und Schwarzmarkt öffnen nach der gewonnenen Etappe."

var run: GameRun:
	set(value):
		if run != null and run.money_changed.is_connected(_on_run_changed):
			run.money_changed.disconnect(_on_run_changed)
		if run != null and run.charms_changed.is_connected(_on_run_changed):
			run.charms_changed.disconnect(_on_run_changed)
		run = value
		# Ein frischer Lauf bekommt einen frischen Laden, ohne Sperren.
		seen_tier = 1
		seen_bays = GameRun.SECRET_BAYS
		tier_notice = ""
		spread = null
		restocks = 0
		selling = false
		_vitrine_grade = GRADE_STAND
		_mirror()
		if run != null:
			run.money_changed.connect(_on_run_changed)
			run.charms_changed.connect(_on_run_changed)
		refresh()

## Die Tore sind offen: gekauft werden darf (scene_root stellt es zwischen zwei Etappen).
var selling := false
## Das stehende Regal - es bleibt, bis NACHSCHUB oder der nächste Besuch es ersetzt.
var spread: ShopStock.Spread = null
## Nachschübe dieses Besuchs: daran wächst die Gebühr.
var restocks := 0
## Die Ladenstufe des letzten Besuchs: steigt sie, nennt das Display, was neu ist.
var seen_tier := 1
var seen_bays := GameRun.SECRET_BAYS
var tier_notice := ""
## Gemeldete Grundrisse in Display-Pixeln (scene_root).
var pack_lie_px := Vector2.ZERO
var dice_case_across_px := 0.0
var charm_disk_px := Vector2.ZERO
## Wett-Ergebnis der gewonnenen Etappe: scene_root setzt es vor open(), das Display zeigt es.
var pending_bet_notice := ""
var bet_notice := ""

# Spiegel des stehenden Regals - Kauf, Schilder und Tests arbeiten dagegen.
var charm_options: Array[Charm] = []
var charm_bought: Array[bool] = []
var packs: Array[Resource] = []
var pack_prices: Array[int] = []
var pack_bought: Array[bool] = []
var patches: Array[Patch] = []
var patch_prices: Array[int] = []
var patch_sold := false

var charm_buttons: Array[Button] = []
var pack_buttons: Array[Button] = []
var patch_buttons: Array[Button] = []
var key_buttons := {}
var _vitrine_grade := GRADE_STAND
var _booking := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

# --- Besuch --------------------------------------------------------------------

## Nach dem Kassieren: das Regal würfelt neu (gesperrte Ware bleibt), die Tore dürfen auf.
func open() -> void:
	bet_notice = pending_bet_notice
	pending_bet_notice = ""
	restocks = 0
	tier_notice = tier_news(seen_tier, run.shop_tier(), run.secret_bays() > seen_bays)
	seen_tier = run.shop_tier()
	seen_bays = run.secret_bays()
	spread = ShopStock.roll(run, spread)
	selling = true
	_vitrine_grade = GRADE_RISE
	_show()

## FERTIG: nur eine Fahrt weiter. Die Tore stellt scene_root.
func close() -> void:
	closed.emit()

## Tore auf (true) oder zu: nur der Wechsel meldet.
func set_selling(on: bool) -> void:
	if selling == on:
		return
	selling = on
	if not on:
		bet_notice = ""
		tier_notice = ""
	_vitrine_grade = GRADE_STAND
	_show()

## Was seit dem letzten Besuch dazukam ("" = nichts).
static func tier_news(from: int, to: int, vault := false) -> String:
	var lines: Array[String] = []
	if vault:
		lines.append(VAULT_NEWS)
	for step: int in TIER_NEWS:
		if step > from and step <= to:
			lines.append(String(TIER_NEWS[step]))
	return "NEU: " + ", ".join(lines) if not lines.is_empty() else ""

## NACHSCHUB: unverkaufte Ware wird ersetzt, verkaufte Plätze neu bestückt; Gesperrtes bleibt.
func restock() -> bool:
	if not restock_allowed():
		if selling:
			purchase_denied.emit()
		return false
	run.add_money(-next_restock_fee())
	restocks += 1
	spread = ShopStock.roll(run, spread, true)
	_vitrine_grade = GRADE_RISE
	_show()
	return true

func restock_allowed() -> bool:
	return run != null and selling and run.can_afford(next_restock_fee())

## Gebühr des nächsten Nachschubs: die ersten je Besuch sind frei; Wechselgeld und hohe Stufe drehen am Rest.
func next_restock_fee() -> int:
	if run == null:
		return FLIP_FEE_BASE
	var paid := restocks - run.free_restocks()
	if paid < 0:
		return 0
	var base := maxi(1, FLIP_FEE_BASE + paid)
	return maxi(0, roundi(base * run.shop_flip_fee_factor()))

## „$3“, oder „GRATIS“, solange ein Nachschub nichts kostet (Gratis-Nachschub, Freiblättern).
func restock_price_text() -> String:
	var fee := next_restock_fee()
	return FREE_TEXT if fee <= 0 else "$%d" % fee

# --- Sperre je Ware ---------------------------------------------------------------

func is_held(kind: String, index: int) -> bool:
	if spread == null:
		return false
	match kind:
		"charm":
			return ShopStock.is_held(spread.charm_held, index)
		"pack":
			return ShopStock.is_held(spread.pack_held, index)
		"patch":
			return spread.patch_held and patch_at(index) != null
	return false

## Liegt auf dem Platz Ware, die sich sperren läßt?
func can_hold(kind: String, index: int) -> bool:
	match kind:
		"charm":
			return _charm_lies(index)
		"pack":
			return _shown_pack(index) != null
		"patch":
			return patch_at(index) != null
	return false

func set_held(kind: String, index: int, on: bool) -> void:
	if spread == null or (on and not can_hold(kind, index)):
		return
	match kind:
		"charm":
			if index >= 0 and index < spread.charm_held.size():
				spread.charm_held[index] = on
		"pack":
			if index >= 0 and index < spread.pack_held.size():
				spread.pack_held[index] = on
		"patch":
			spread.patch_held = on

## Rechtsklick auf eine Ware: sperren oder freigeben. false = dort liegt nichts.
func toggle_hold(kind: String, index: int) -> bool:
	if not selling or not can_hold(kind, index):
		return false
	set_held(kind, index, not is_held(kind, index))
	return true

## Mittelklick auf einen Charm-Platz: ignorieren, auf dem leeren Platz zurücknehmen. false = dort geht beides nicht.
func toggle_ignore(index: int) -> bool:
	if run == null or spread == null or not selling:
		return false
	if not (ShopStock.unignore(run, spread, index) if is_ignored(index)
			else _charm_lies(index) and ShopStock.ignore(run, spread, index)):
		return false
	_vitrine_grade = GRADE_STAND
	_show()
	return true

func is_ignored(index: int) -> bool:
	return spread != null and spread.ignored.has(index)

func _wares() -> Array:
	var out: Array = []
	for i in charm_options.size():
		out.append(["charm", i])
	for seat in packs.size():
		out.append(["pack", seat])
	for k in patches.size():
		out.append(["patch", k])
	return out

func any_held() -> bool:
	return _wares().any(func(w: Array) -> bool: return is_held(w[0], w[1]))

## Die Taste SPERRE: ohne Sperre sperrt sie alles, sonst gibt sie alles frei.
func toggle_lock() -> void:
	var on := not any_held()
	for ware: Array in _wares():
		set_held(ware[0], ware[1], on)
	_refresh_buttons()

func _hold_hint(kind: String, index: int) -> String:
	if not selling:
		return ""
	return " " + (HELD_HINT if is_held(kind, index) else HOLD_HINT)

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
		patches = []
		patch_prices = []
		patch_sold = false
		return
	for i in spread.packs.size():
		spread.pack_prices[i] = ShopStock.pack_price(run, spread.packs[i])
	for i in spread.patches.size():
		spread.patch_prices[i] = ShopStock.patch_price(run, spread.patches[i])
	charm_options = spread.charm_options
	charm_bought = spread.charm_bought
	packs = spread.packs
	pack_prices = spread.pack_prices
	pack_bought = spread.pack_bought
	patches = spread.patches
	patch_prices = spread.patch_prices
	patch_sold = spread.patch_sold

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
	if pack_lie_px == Vector2.ZERO:
		return room * 0.9
	var card := pack_lie_px * PLACE_ROOM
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
	for i in SecretShopView.charm_seats():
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
	for i in SecretShopView.charm_seats():
		out.append(Rect2(_tub_seat(part_px("charm%d" % i)) - pad * 0.5, pad))
	return out

## Schild und Wanne eines Patch-Platzes.
func patch_plate_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for k in SecretShopView.patch_seats():
		out.append(part_px("patch_sign%d" % k).merge(part_px("patch%d" % k)))
	return out

## Die Mulde einer Kachel (Display-Pixel): Spitzen quer, Kanten längs.
func patch_pad_size() -> Vector2:
	var tile := Vector2(PatchTileBody.outer_radius() * 2.0, PatchTileBody.INRADIUS * 2.0)
	return (tile + PATCH_PAD_ROOM) * unit()

func patch_seat_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var pad := patch_pad_size()
	for k in SecretShopView.patch_seats():
		out.append(Rect2(_tub_seat(part_px("patch%d" % k)) - pad * 0.5, pad))
	return out

## Was unter dem Pixel liegt: {kind: "charm"/"patch"/"pack"/"key", index}; {} = nichts.
func hit_at(pixel: Vector2) -> Dictionary:
	if not places_laid_out():
		return {}
	for i in SecretShopView.charm_seats():
		if part_px("charm_sign%d" % i).merge(part_px("charm%d" % i)).has_point(pixel):
			return {"kind": "charm", "index": i}
	for k in SecretShopView.patch_seats():
		if part_px("patch_sign%d" % k).merge(part_px("patch%d" % k)).has_point(pixel):
			return {"kind": "patch", "index": k}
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
		out.append(charm_options[i] if _charm_lies(i) else null)
	return out

## Liegt auf dem Platz ein käuflicher Charm oder Ausbau?
func _charm_lies(index: int) -> bool:
	if index < 0 or index >= charm_options.size() or charm_bought[index]:
		return false
	return run == null or not ShopStock.way_lapsed(run, charm_options[index])

## Fiel das Angebot dieses Platzes weg, ohne gekauft zu sein?
func _way_fell(index: int) -> bool:
	return spread != null and (spread.lapsed.has(index)
		or (index >= 0 and index < charm_options.size() and not charm_bought[index] and not _charm_lies(index)))

## Der Platz im Dock, dem der Ausbau auf Platz index gilt (-1 = dort liegt keiner).
func way_target(index: int) -> int:
	return run.way_target(charm_options[index]) if run != null and _charm_lies(index) else -1

## Das SCHILD eines Paket-Platzes: Bahn links, Preis bzw. Zustand rechts.
func place_sign(seat: int) -> Dictionary:
	var lane: int = GameRun.shop_pack_kind_for(seat)
	var pack := pack_at(seat)
	var word := String(LANE_WORDS.get(lane, ""))
	if pack != null:
		word = String(sign_words(pack)["word"]) if sure_name(pack) == "" else sure_name(pack).to_upper()
	var out := {"word": word, "closed": not selling, "locked": is_held("pack", seat),
		"tint": ware_tint(pack) if pack != null else NEON_TEXT}
	if pack != null:
		out["gem"] = Pack.rarity_color(rarity_of(pack))
	if sure_name(pack) != "":
		out["word_share"] = 0.64
	if pack == null or seat >= pack_prices.size():
		out["sold"] = true
		return out
	var price := pack_prices[seat]
	var full := _store_blocked(pack)
	var afford := _affords(price) and not full
	out.merge({"price": STORE_FULL_TEXT if full else price_words(price), "affordable": afford,
		"price_color": CasinoStyle.MONEY if afford else CasinoStyle.MONEY.darkened(0.55),
		"sold": seat < pack_bought.size() and pack_bought[seat]}, true)
	return out

## Was ein Paket sicher enthält ("" = nichts versprochen).
static func sure_name(pack: Resource) -> String:
	return String(pack.call("sure_name")) if pack is CardPack or pack is ModulePack else ""

## Die Seltenheit einer Paket-Ware (0 = gewöhnlich).
static func rarity_of(pack: Resource) -> int:
	if pack is ModulePack:
		return (pack as ModulePack).grade
	return int(pack.get("rarity")) if pack != null else 0

## Am vollen Lager ist kein Stempel und kein Karten-/Essenz-Paket kaufbar.
const STORE_FULL_TEXT := "Lager voll"

func _store_blocked(pack: Resource) -> bool:
	return run != null and GameRun.takes_store_place(pack) and run.store_full()

## Das SCHILD eines Charm-Platzes: Seltenheit und Preis; den Namen trägt die Diskette. Ein Ausbau sagt statt der Seltenheit
## sein Wort, in der Farbe der Seltenheit SEINER Richtung.
func charm_sign(index: int) -> Dictionary:
	var out := {"word": CHARM_WORD, "closed": not selling}
	if index < 0 or index >= charm_options.size():
		out["sold"] = true
		return out
	var charm := charm_options[index]
	var afford := charm_affordable(index)
	var sold := not _charm_lies(index)
	var shade: Color = Charm.RARITY_COLORS[charm.ware_rarity()]
	out.merge({"tint": shade, "price": charm_tag_text(index), "affordable": afford,
		"price_color": CasinoStyle.MONEY if afford else CasinoStyle.MONEY.darkened(0.55),
		"locked": is_held("charm", index), "sold": sold}, true)
	if not sold:
		out.merge({"word": WAY_WORD if charm.way != "" else String(Lexikon.CHARM_RARITY_NAMES[charm.rarity]).to_upper(), "gem": shade,
			"word_tint": JewelParts.INK if JewelParts.is_plain(shade) else shade.lerp(JewelParts.INK, 0.25),
			"word_share": 0.64}, true)
	elif selling and is_ignored(index):
		out.merge({"state": IGNORED_TEXT, "price_color": ShopPlaceBody.GREY}, true)
	elif selling and _way_fell(index):
		out.merge({"state": LAPSED_TEXT, "price_color": ShopPlaceBody.GREY}, true)
	return out

## Bezahlbar - ein Charm am vollen Dock im Tausch gegen irgendeinen eigenen, ein Ausbau braucht keinen Projektor.
func charm_affordable(index: int) -> bool:
	if run == null or index < 0 or index >= charm_options.size():
		return false
	var price := _charm_price(charm_options[index])
	if charm_options[index].way != "":
		return _charm_lies(index) and _affords(price)
	if not run.charms_full():
		return _affords(price)
	return range(run.owned_charms.size()).any(func(i: int) -> bool: return run.can_swap_charm(i, price))

## Das Preisschild eines Charm-Platzes ("gekauft" / "leer" / "gratis" / "$n").
func charm_tag_text(index: int) -> String:
	if index < 0 or index >= charm_options.size():
		return ""
	if is_ignored(index):
		return IGNORED_TEXT.to_lower()
	if _way_fell(index):
		return LAPSED_TEXT.to_lower()
	if charm_bought[index]:
		return "gekauft"
	return price_words(_charm_price(charm_options[index]))

func price_words(price: int) -> String:
	return "gratis" if price <= 0 else price_tag(price)

## Sorte groß, Art klein, dazu die Seltenheit. Rein und prüfbar.
static func sign_words(pack: Resource) -> Dictionary:
	if pack is CardPack:
		var card_pack := pack as CardPack
		return {"word": _sort_word(CardPack.sort_name(card_pack.sort)),
			"line": "Stempel-Paket", "grade": Pack.rarity_name(card_pack.rarity).to_upper()}
	if pack is ModulePack:
		var module_pack := pack as ModulePack
		return {"word": "MODULE", "line": "Modul-Paket",
			"grade": Pack.rarity_name(module_pack.grade).to_upper()}
	if pack is Pack:
		return {"word": "SONDER", "line": String((pack as Pack).display_name)}
	return {"word": "", "line": ""}

static func _sort_word(sort_name: String) -> String:
	var word := sort_name.split("-")[0].to_upper()
	return String(LANE_WORDS[GameRun.LANE_SOULS]) if word == "ESSENZ" else word

# --- Auskunft fürs INFO-DISPLAY ----------------------------------------------------

## Die Auskunft eines Paket-Platzes ({} = leer).
func pack_info(seat: int) -> Dictionary:
	var pack := _shown_pack(seat)
	if pack == null:
		return {}
	var words := sign_words(pack)
	var body := ""
	if pack is CardPack:
		body = CardPack.info_body(pack as CardPack)
	elif pack is ModulePack:
		body = ModulePack.info_body(pack as ModulePack)
	elif pack is Pack:
		body = (pack as Pack).description
	var grade := String(words.get("grade", ""))
	var title := "%s · %s" % [String(words["word"]), String(words["line"])]
	if grade != "":
		title += " · " + grade
	var price := pack_prices[seat] if seat < pack_prices.size() else 0
	return {"title": title, "body": body + _hold_hint("pack", seat),
		"price": STORE_FULL_TEXT if _store_blocked(pack) else price_words(price),
		"price_color": CasinoStyle.MONEY, "net": null}

## Die Auskunft eines Charm-Platzes ({} = leer).
func charm_info(index: int) -> Dictionary:
	if is_ignored(index):
		var out_of_run := charm_options[index]
		return {"title": "%s%s · %s" % [out_of_run.display_name, " · " + WAY_WORD if out_of_run.way != "" else "", IGNORED_TEXT],
			"body": IGNORED_BODY, "price": "", "price_color": CasinoStyle.MONEY, "net": null}
	var stock := charm_stock()
	if index < 0 or index >= stock.size() or stock[index] == null:
		return {}
	var charm: Charm = stock[index]
	var out := {"title": charm.display_name, "body": "", "price": charm_tag_text(index), "price_color": CasinoStyle.MONEY, "net": null}
	if charm.way != "":
		out["title"] = "%s · %s · %s" % [charm.display_name, WAY_WORD, String(Lexikon.CHARM_RARITY_NAMES[charm.ware_rarity()]).to_upper()]
		var now := PathText.plain_charm(run.owned_charms[run.way_target(charm)])
		out["body"] = _with_hold_hint("%s\nBisher: %s\n%s." % [PathText.plain_charm(charm), now, PathText.way_offer_text(charm.way)], index)
		return out
	var body := PathText.plain_charm(charm)
	var ways := "" if Prestige.ENABLED else PathText.ways_text(charm)
	if ways != "":
		body += "\n" + ways + "."
	if run != null and run.charms_full():
		body += " " + SWAP_HINT
	out["body"] = PathText.with_hover(_with_hold_hint(body, index), ItemPath.charm(charm.id))
	return out

## Die Hinweise weichen, wenn der Text sonst unlesbar klein würde: erst Ignorieren, dann die Sperre.
func _with_hold_hint(body: String, index: int) -> String:
	var whole := body + _hold_hint("charm", index)
	if selling and SecretShopInfoView.fits(whole + " " + IGNORE_HINT):
		return whole + " " + IGNORE_HINT
	return whole if SecretShopInfoView.fits(whole) else body

# --- Das PATCH-FELD -------------------------------------------------------------------

## Hat der Lauf eine Expansion? Ohne bleibt das Feld zu („KEINE EXPANSION“).
func patch_field_open() -> bool:
	return run != null and not run.rig.is_empty()

## Je Platz der ausliegende Patch (null = leer, verkauft oder keine Expansion), index-treu.
func patch_stock() -> Array:
	var out: Array = []
	for k in SecretShopView.patch_seats():
		out.append(patch_at(k))
	return out

func patch_at(index: int) -> Patch:
	if patch_sold or index < 0 or index >= patches.size():
		return null
	return patches[index]

func patch_price_at(index: int) -> int:
	return patch_prices[index] if index >= 0 and index < patch_prices.size() else 0

## Warum dieser Patch nicht zu kaufen ist ("" = kaufbar; eine volle Expansion fragt nur den Platz).
func patch_refusal(index: int) -> String:
	var patch := patch_at(index)
	if patch == null or run == null:
		return "Kein Patch."
	if not selling:
		return "Das Regal ist zu."
	if not _affords(patch_price_at(index)):
		return "Zu wenig Geld."
	if patch_slots(index).is_empty():
		return run.patch_refusal(patch)
	return ""

## Die Plätze seiner Expansion, auf die der Patch stecken darf (bei freiem Platz: nur der).
func patch_slots(index: int) -> Array[int]:
	var out: Array[int] = []
	var patch := patch_at(index)
	if patch == null or run == null or run.rig.get_expansion(patch.expansion) == null:
		return out
	if run.patch_refusal(patch) == "":
		out.append(run.rig.get_expansion(patch.expansion).free_slot())
		return out
	for slot in Expansion.SLOTS:
		if run.patch_refusal(patch, slot) == "":
			out.append(slot)
	return out

## Muß der Spieler am Feld wählen, welcher Patch weicht?
func patch_needs_slot(index: int) -> bool:
	var patch := patch_at(index)
	return patch != null and run != null and run.patch_refusal(patch) != "" and not patch_slots(index).is_empty()

## Steckende Patches, die diese Firmware abschafft (Namen samt Zahl), leer ohne.
func patch_conflicts(index: int) -> Array[String]:
	var out: Array[String] = []
	var patch := patch_at(index)
	if patch == null or run == null or not patch.is_firmware:
		return out
	for patch_id in run.rig.firmware_conflicts(patch.id):
		var n := run.rig.copies(patch_id)
		out.append(Patch.name_of(patch_id) + (" ×%d" % n if n > 1 else ""))
	return out

## Das SCHILD eines Patch-Platzes: Expansion und Preis oben, darunter der Patch in seiner Seltenheit,
## dann seine Wirkung; die Seltenheit trägt auch die Lichtkante.
func patch_sign(index: int) -> Dictionary:
	if not patch_field_open():
		return {"word": "", "state": NO_EXPANSION_TEXT if index == 0 else "", "closed": true,
			"cover": true, "price_color": ShopPlaceBody.GREY, "tint": NEON_TEXT}
	var out := {"word": PATCH_WORD, "closed": not selling, "word_share": 0.62}
	var patch := patch_at(index)
	if patch == null:
		out["sold"] = true
		return out
	var price := patch_price_at(index)
	var afford := _affords(price) and patch_refusal(index) in ["", "Das Regal ist zu."]
	var tint := Patch.FIRMWARE_COLOR if patch.is_firmware else Patch.rarity_color(patch.rarity)
	out.merge({"word": Expansion.name_of(patch.expansion).to_upper(), "line": patch.display_name,
		"locked": is_held("patch", index),
		"effect": patch.text(), "tint": tint, "gem": tint, "price": price_tag(price), "affordable": afford,
		"price_color": CasinoStyle.MONEY if afford else CasinoStyle.MONEY.darkened(0.55)}, true)
	return out

## Die Auskunft eines Patch-Platzes: Name, Seltenheit, Expansion, Wirkung; Firmware nennt, was sie abschafft.
func patch_info(index: int) -> Dictionary:
	if not patch_field_open():
		return {"title": "PATCH-FELD · " + NO_EXPANSION_TEXT, "body": PATCH_IDLE_BODY, "price": "", "net": null}
	var patch := patch_at(index)
	if patch == null:
		return {}
	var lines: Array[String] = [patch.text()]
	var conflicts := patch_conflicts(index)
	if not conflicts.is_empty():
		lines.append("Schafft ab: " + ", ".join(conflicts) + " - sie bleiben ohne Wirkung stecken.")
	if patch_needs_slot(index):
		lines.append("Alle Plätze belegt: du wählst am Feld, welcher Patch weicht.")
	var refusal := patch_refusal(index)
	if refusal != "" and refusal != "Das Regal ist zu." and refusal != "Zu wenig Geld.":
		lines.append(refusal)
	return {"title": "%s · %s · %s" % [patch.display_name, patch.rarity_label(),
		Expansion.name_of(patch.expansion).to_upper()], "body": " ".join(lines) + _hold_hint("patch", index),
		"price": price_tag(patch_price_at(index)), "price_color": CasinoStyle.MONEY, "net": null}

## Bucht den Patch (slot = der Platz, der weicht; −1 = der freie). Book first: das Feld ist danach leer.
func buy_patch(index: int, slot := -1) -> bool:
	if run == null or not selling or spread == null:
		return false
	if not ShopStock.buy_patch(run, spread, index, slot):
		purchase_denied.emit()
		return false
	_vitrine_grade = GRADE_STAND
	_show()
	return true

func _on_patch_button(index: int) -> void:
	if patch_at(index) == null or not selling:
		return
	if patch_refusal(index) != "":
		purchase_denied.emit()
		return
	patch_pressed.emit(index)

## Die Auskunft einer Taste.
func key_info(key: String) -> Dictionary:
	var state := key_state(key)
	match key:
		"key_restock":
			return {"title": "NACHSCHUB · " + String(state["price"]),
				"body": "Ersetzt die Ware im Regal und füllt verkaufte Plätze; Gesperrtes bleibt. %s je Besuch frei, jeder weitere kostet $1 mehr." % (
					"Der erste ist" if run == null or run.free_restocks() == 1 else "Die ersten %d sind" % run.free_restocks())}
		"key_lock":
			return {"title": "SPERRE",
				"body": "Gesperrte Ware übersteht Nachschub und Besuche, bis du sie kaufst. Die Taste sperrt alles oder gibt alles frei, ein Rechtsklick eine einzelne Ware."}
		"key_done":
			return {"title": "FERTIG", "body": "Weiter zur Werkstatt oder zur Grube. Der Laden bleibt offen, bis du dort die Etappe beginnst."}
	return {}

## Die Ruhe-Auskunft: Laden offen (Neues und Wett-Ergebnis, darunter der Stand) oder Etappe läuft.
## Mit Schulden nennt die Zeile rot Kontostand und Rahmen.
func idle_info() -> Dictionary:
	var debt := debt_line()
	if not selling:
		if debt != "":
			return {"title": CLOSED_TITLE, "sub": debt, "sub_color": CasinoStyle.RED}
		return {"title": CLOSED_TITLE,
			"sub": CLOSED_LINE}
	if debt != "":
		return {"title": SecretShopView.IDLE_TITLE, "sub": debt, "sub_color": CasinoStyle.RED,
			"status": status_line()}
	var news: Array[String] = []
	for line: String in [tier_notice, bet_notice]:
		if line != "":
			news.append(line)
	return {"title": SecretShopView.IDLE_TITLE,
		"sub": " · ".join(news) if not news.is_empty() else IDLE_SELLING, "status": status_line(),
		"sub_color": CasinoStyle.GOLD if not news.is_empty() else SecretShopInfoView.HINT_COLOR}

## Womit der Spieler rechnet: Geld, was als Nächstes kommt, freie Plätze.
func status_line() -> String:
	if run == null:
		return ""
	return "Geld %s · %s · Lager %d frei · Charms %d/%d" % [signed_money(run.money), StageText.shop_line(run.stage_state()),
		run.store_free(), run.owned_charms.size(), run.charm_capacity()]

## „Kontostand −$23 · Rahmen −$50“ (samt Rabatt), solange Schulden stehen; sonst "".
func debt_line() -> String:
	if run == null or run.money >= 0:
		return ""
	var line := "Kontostand %s · Rahmen −$%d" % [signed_money(run.money), run.credit_limit()]
	var off := discount_percent()
	if off > 0:
		line += " · Rabattcode −%d %%" % off
	return line

## Geld mit echtem Minus: „−$23“, „$12“.
static func signed_money(amount: int) -> String:
	return "−$%d" % absi(amount) if amount < 0 else "$%d" % amount

## Rabatt der Expansions auf Regal-Preise in ganzen Prozent (0 = keiner).
func discount_percent() -> int:
	if run == null:
		return 0
	return roundi((1.0 - run.rig.shop_price_factor(run.money)) * 100.0)

## Ein Preisschild; mit Rabattcode als reduziert markiert („$11 -8%“, die Schild-Schrift kennt kein −).
func price_tag(price: int) -> String:
	var off := discount_percent()
	return price_text(price) + (" -%d%%" % off if off > 0 else "")

func _affords(price: int) -> bool:
	return run != null and run.can_afford(price)

## Stand einer Taste: Aufschrift, Preis, bedienbar, leuchtend.
func key_state(key: String) -> Dictionary:
	match key:
		"key_restock":
			return {"text": "NACHSCHUB", "price": restock_price_text() if selling else "gesperrt",
				"enabled": restock_allowed(), "lit": selling}
		"key_lock":
			var held := any_held()
			return {"text": "GESPERRT" if held else "SPERRE", "price": "",
				"enabled": run != null and spread != null, "lit": held, "locked": held}
		"key_done":
			return {"text": "FERTIG", "price": "", "enabled": selling, "lit": selling}
	return {}

# --- Knöpfe ----------------------------------------------------------------------

func refresh() -> void:
	if not places_laid_out():
		return
	if charm_buttons.is_empty():
		for i in SecretShopView.charm_seats():
			var button := CasinoStyle.ghost_button(self, "Charm%d" % i)
			button.pressed.connect(buy_charm.bind(i))
			button.set_meta(&"sfx_silent", true)
			charm_buttons.append(button)
		for seat in place_count():
			var button := CasinoStyle.ghost_button(self, "Paket%d" % seat)
			button.pressed.connect(buy_pack.bind(seat))
			button.set_meta(&"sfx_silent", true)
			pack_buttons.append(button)
		for k in SecretShopView.patch_seats():
			var button := CasinoStyle.ghost_button(self, "Patch%d" % k)
			button.pressed.connect(_on_patch_button.bind(k))
			button.set_meta(&"sfx_silent", true)
			patch_buttons.append(button)
		for key: String in KEYS:
			var button := CasinoStyle.ghost_button(self, key)
			button.pressed.connect(press_key.bind(key))
			key_buttons[key] = button
	for i in charm_buttons.size():
		_fit(charm_buttons[i], charm_plate_rects()[i])
	for seat in pack_buttons.size():
		_fit(pack_buttons[seat], place_plate_rects()[seat])
	for k in patch_buttons.size():
		_fit(patch_buttons[k], patch_plate_rects()[k])
	for key: String in key_buttons:
		_fit(key_buttons[key], part_px(key))
	_refresh_buttons()

func _fit(button: Button, display_rect: Rect2) -> void:
	button.position = display_rect.position - position
	button.size = display_rect.size

## Taub ist ein Knopf nur, wo keine Ware liegt oder das Tor zu ist: was am Geld oder am Platz
## scheitert, antwortet mit dem Ton der Ablehnung.
func _refresh_buttons() -> void:
	if charm_buttons.is_empty() or run == null:
		return
	for i in charm_buttons.size():
		charm_buttons[i].disabled = not selling or not can_hold("charm", i)
	for seat in pack_buttons.size():
		pack_buttons[seat].disabled = not selling or not can_hold("pack", seat)
	for k in patch_buttons.size():
		patch_buttons[k].disabled = not selling or not can_hold("patch", k)
	for key: String in key_buttons:
		(key_buttons[key] as Button).disabled = not selling if key == "key_restock" \
			else not bool(key_state(key).get("enabled", false))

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
	# Mitten in einer Buchung wartet der Abgleich: sonst stellte er die Diskette, die gerade fliegt, noch einmal auf.
	if not _booking and spread != null and run != null and ShopStock.drop_lapsed(run, spread):
		_vitrine_grade = GRADE_STAND
		_show()
		return
	_mirror()
	_refresh_buttons()

# --- Käufe ----------------------------------------------------------------------

static func price_text(price: int) -> String:
	return "$%d" % price

static func price_tint(price: int, money: int, credit := 0) -> Color:
	return CasinoStyle.MONEY if money - price >= -credit else CasinoStyle.RED

func _charm_price(charm: Charm) -> int:
	return ShopStock.charm_price(run, charm)

## Der EINE Kaufweg eines Paket-Platzes: Pakete buchen Preis und Öffnung zugleich, die
## Sonder-Karte geht versiegelt ins Lager.
func buy_pack(seat: int) -> void:
	var pack := _shown_pack(seat)
	if pack == null or run == null or not selling:
		return
	var price := pack_prices[seat]
	if not _affords(price) or _store_blocked(pack):
		purchase_denied.emit()
		return
	var bought := false
	if pack is Pack:
		bought = run.purchase_pack(pack as Pack, price)
	elif pack is CardPack:
		bought = run.purchase_card_pack(pack as CardPack, price) != null
	elif pack is ModulePack:
		bought = not run.purchase_module_pack(pack as ModulePack, price).is_empty()
	if not bought:
		return
	pack_bought[seat] = true
	set_held("pack", seat, false)
	shop_pack_purchased.emit(seat)
	_vitrine_grade = GRADE_STAND
	_show()

## Kauft den Charm eines Platzes (je einmal); am vollen Dock beginnt der Tausch, nur ein Ausbau braucht keinen.
func buy_charm(index: int) -> void:
	if run == null or not selling or not _charm_lies(index):
		return
	var charm := charm_options[index]
	if not charm_affordable(index):
		purchase_denied.emit()
		return
	if charm.way != "":
		_buy_way(index)
		return
	if run.charms_full():
		charm_swap_requested.emit(index)
		return
	charm_purchasing.emit(index)
	run.purchase_charm(charm, _charm_price(charm))
	_mark_charm_sold(index)

func _buy_way(index: int) -> void:
	var offer := charm_options[index]
	var price := _charm_price(offer)
	if not run.can_install_way(offer, price):
		purchase_denied.emit()
		return
	_booking = true
	charm_purchasing.emit(index)
	run.install_way(offer, price)
	_booking = false
	_mark_charm_sold(index)

## Was der Tausch gegen den eigenen Charm auf Platz owned kostet (negativ = es kommt Geld heraus).
func swap_cost(index: int, owned: int) -> int:
	return run.charm_swap_cost(owned, _charm_price(charm_options[index]))

## Darf der eigene Charm auf Platz owned für diesen weichen?
func can_swap(index: int, owned: int) -> bool:
	return run != null and selling and can_hold("charm", index) and charm_options[index].way == "" \
		and run.can_swap_charm(owned, _charm_price(charm_options[index]))

## Bucht den TAUSCH: der eigene Charm auf Platz owned weicht, der des Regals kommt.
func swap_charm(index: int, owned: int) -> bool:
	if not can_swap(index, owned):
		purchase_denied.emit()
		return false
	_booking = true
	charm_purchasing.emit(index)
	run.swap_charm(owned, charm_options[index], _charm_price(charm_options[index]))
	_booking = false
	_mark_charm_sold(index)
	return true

func _mark_charm_sold(index: int) -> void:
	charm_bought[index] = true
	set_held("charm", index, false)
	ShopStock.drop_lapsed(run, spread)
	_vitrine_grade = GRADE_STAND
	_show()

# --- Testwerkzeug ----------------------------------------------------------------

## Debug-Taste AUSBAU: legt dem ersten eigenen, unausgebauten Charm eine Richtung auf den ersten Platz, beim nächsten Druck die
## andere. Hat keiner eine, kommt erst der Hausjoker ins Dock. false = Laden zu oder kein Platz.
func debug_lay_way() -> bool:
	if run == null or spread == null or not selling or charm_options.is_empty():
		return false
	var target := _first_open_charm()
	if target == null and not run.purchase_charm(Charm.house_joker(), 0):
		return false
	target = _first_open_charm()
	var lying := charm_options[0].way if _charm_lies(0) else ""
	var next := CharmWay.of(target.id)[0]
	if lying == next:
		next = CharmWay.other(next)
	ShopStock.lay_way(run, spread, 0, next)
	_vitrine_grade = GRADE_STAND
	_show()
	return true

func _first_open_charm() -> Charm:
	for charm in run.owned_charms:
		if charm.way == "" and CharmWay.has(charm.id):
			return charm
	return null

## Die Namensfarbe eines Pakets: Sorte bzw. Stufe.
static func ware_tint(item: Object) -> Color:
	if item is ModulePack:
		return ModulePack.TINT
	if item is CardPack:
		return StampStoreView.card_pack_tint((item as CardPack).sort)
	if item is Pack:
		return StampStoreView.pack_tint(item as Pack)
	return NEON_TEXT

## Der Ton einer Essenz-Zeile; ein dunkler Ton wird auf ein lesbares Maß gehoben.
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
