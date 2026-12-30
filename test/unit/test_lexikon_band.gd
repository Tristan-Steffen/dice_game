extends GutTest
## LexikonBand: die reine Ordnung des Bands.

func test_jeder_eintrag_liegt_genau_einmal() -> void:
	var seen := {}
	for row in LexikonBand.rows():
		var ids: Array = row["ids"] if row["kind"] == LexikonBand.KIND_GRID else ([row["id"]] if row["kind"] == LexikonBand.KIND_ROW else [])
		for id: String in ids:
			assert_false(seen.has(id), "doppelt: %s" % id)
			seen[id] = true
	assert_eq(seen.size(), Lexikon.entries().size(), "alles liegt auf dem Band")
	assert_false(seen.has(Lexikon.EXPANSION), "Geparktes fehlt")

func test_zeilen_schliessen_luekenlos_an() -> void:
	var rows := LexikonBand.rows()
	var v := 0.0
	for row in rows:
		assert_almost_eq(float(row["v"]), v, 0.001)
		assert_gt(float(row["h"]), 0.0)
		v += float(row["h"])
	assert_almost_eq(LexikonBand.length(rows), v + LexikonBand.TAIL, 0.001)
	var chapters := LexikonBand.chapters(rows)
	assert_eq(chapters.size(), 7)
	for i in range(1, chapters.size()):
		assert_almost_eq(float(chapters[i]["from"]), float(chapters[i - 1]["to"]), 0.001)

func test_das_fach_verschiebt_nur_was_darunter_liegt() -> void:
	var closed := LexikonBand.rows()
	var id := "charm:%s" % Charm.LADYBUG
	var open := LexikonBand.rows(id)
	assert_eq(open.size(), closed.size() + 1)
	var at := LexikonBand.index_of(closed, id)
	assert_eq(LexikonBand.index_of(open, id), at)
	assert_eq(open[at + 1]["kind"], LexikonBand.KIND_DRAWER)
	assert_eq(open[at]["ids"][open[at + 1]["column"]], id)
	for i in range(at + 1, closed.size()):
		assert_almost_eq(float(open[i + 1]["v"]), float(closed[i]["v"]) + float(open[at + 1]["h"]), 0.001)

func test_fragen_nach_ort_und_kapitel() -> void:
	var rows := LexikonBand.rows()
	for i in [0, 7, rows.size() - 1]:
		assert_eq(LexikonBand.index_at(rows, float(rows[i]["v"]) + 0.01), i)
	assert_eq(LexikonBand.index_at(rows, -5.0), 0)
	assert_eq(LexikonBand.index_at(rows, 1e6), rows.size() - 1)
	assert_eq(LexikonBand.index_of(rows, "gibtsnicht"), -1)
	var charms := LexikonBand.chapter_start(rows, Lexikon.CAT_CHARMS)
	var last := charms
	for rarity in range(0, 5):
		var start := LexikonBand.chapter_start(rows, Lexikon.CAT_CHARMS, rarity)
		assert_gt(start, last)
		last = start

func test_koerper_liegen_in_ihrer_zeile() -> void:
	var keys := {}
	for row in LexikonBand.rows():
		for spec in LexikonBand.bodies(row):
			assert_false(keys.has(spec["key"]), spec["key"])
			keys[spec["key"]] = true
			assert_between(float(spec["v"]), float(row["v"]), float(row["v"]) + float(row["h"]))
			assert_between(float(spec["u"]), 0.5, LexikonBand.WIDTH - 0.5)
	assert_true(keys.has("part|part:%s|0" % ComboPart.RELAY))

## Der Anfang steht vor der Reihe, darin je Ausbau genau ein Feld.
func test_der_weg_hat_ein_feld_je_ausbau() -> void:
	for id in ItemPath.keys():
		var steps := LexikonBand.path_tokens(id).map(func(t: Dictionary) -> int: return t["step"]).filter(func(step: int) -> bool: return step > 0)
		assert_eq(steps, range(1, ItemPath.last(id) + 1), id)
	var texts := func(id: String) -> Array: return LexikonBand.path_tokens(id).map(func(t: Dictionary) -> String: return t["text"])
	assert_eq(texts.call("charm:house_joker"), ["+4 Mult →", "+8", "+14", "+24", "◇"])
	assert_eq(texts.call("part:relay"), ["gefunden in Stufe I →", "II", "III", "◇"])
	assert_eq(texts.call("charm:echo_chamber"), ["+1 Auslösung →", "+2", "+3", "+4", "◇"])
	assert_eq(texts.call("charm:full_counter"), ["+10 Basis außerhalb", "+25", "◇"])
	assert_eq(texts.call("charm:top_hat"), ["◇"])
	assert_eq(texts.call("essence:krypton"), ["◇"])

func test_jeder_weg_bleibt_in_seiner_spalte() -> void:
	for id in ItemPath.keys():
		var width := LexikonBand.drawer_width() if ItemPath.kind_of(id) == ItemPath.CHARM else LexikonBand.text_width(id)
		var plan := LexikonBand.path_layout(id, width)
		for spec: Dictionary in plan["steps"]:
			assert_lte((spec["rect"] as Rect2).end.x, width, "%s: %s" % [id, spec["text"]])
		assert_almost_eq((plan["master"]["rect"] as Rect2).end.y, LexikonBand.path_height(id, width), 0.001, id)

## Der gemessene Platz reicht für den gesetzten Text.
func test_kein_text_ist_hoeher_als_sein_platz() -> void:
	for id: String in Lexikon.entries():
		var is_charm: bool = Lexikon.entry(id)["category"] == Lexikon.CAT_CHARMS
		var width := LexikonBand.drawer_width() if is_charm else LexikonBand.text_width(id)
		var text := LexikonText.new()
		text.set_source(Lexikon.entry(id)["body"], id)
		assert_lte(text.measure(width * LexikonBand.PX, LexikonBand.TEXT_PX),
			LexikonBand.text_height(id, width) * LexikonBand.PX + 1.0, id)
		text.free()
