extends GutTest
## Die GLAS-ANSICHT: das Netz-Raster des ganzen Vorrats, wie es auf dem geschlossenen
## Gruben-Glas liegt. Sitz i = Zelle i, in POOL-Spalten - die räumliche Entsprechung
## ist der Sinn der Übung. Bedienung wie am Pool-Tray: TIPPEN wählt, ZIEHEN legt um.
## Das Fenster malt nur und MELDET die zwei Gesten; gebucht wird draußen.

## Das Loch des Vorrats ist breiter als tief - das Fenster liegt genau darauf.
const RECT := Vector2(880, 700)

var view: DeckGlassView
var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	view = DeckGlassView.new()
	view.size = RECT
	add_child_autofree(view)
	view.visible = true
	view.show_pool("Wohin mit Sechser?", run.owned_pool, 6)

func test_das_raster_zeigt_den_GANZEN_vorrat_in_buch_ordnung() -> void:
	await wait_frames(2)
	var grid := view.grid()
	assert_not_null(grid, "das Raster steht")
	assert_eq(grid.tiles.size(), run.owned_pool.size(), "jede Kachel ein Besitz-Platz")
	assert_eq(grid.columns, 6, "und es liest in den POOL-Spalten")
	assert_true(grid.reorder_enabled, "Ziehen legt um")

func test_die_frage_steht_ueber_dem_raster() -> void:
	await wait_frames(2)
	assert_eq(view.title(), "Wohin mit Sechser?")
	var head: Label = view.get_node("Frage")
	assert_eq(head.text, "Wohin mit Sechser?")
	assert_lt(head.get_global_rect().end.y,
		view.get_node("RasterHost").get_global_rect().position.y + 1.0,
		"der Kopf steht über dem Raster, nicht darin")

func test_ein_tipp_meldet_den_pool_platz() -> void:
	await wait_frames(2)
	var seen := []
	view.cell_pressed.connect(func(index: int) -> void: seen.append(index))
	view.grid().tiles[11].pressed.emit()
	assert_eq(seen, [11], "genau der getippte Sitz")

func test_ein_zug_meldet_beide_plaetze() -> void:
	await wait_frames(2)
	var seen := []
	view.cells_reordered.connect(func(a: int, b: int) -> void: seen.append([a, b]))
	var grid := view.grid()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	grid._on_tile_input(press, 2)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.global_position = grid.tiles[9].get_global_rect().get_center()
	grid._on_tile_input(release, 2)
	assert_eq(seen, [[2, 9]], "Ausgang und Ziel")

func test_das_raster_folgt_der_buchung() -> void:
	await wait_frames(2)
	var moved := run.owned_pool[0]
	run.swap_pool(0, 4)
	view.show_pool(view.title(), run.owned_pool, 6)
	await wait_frames(2)
	assert_eq(view.grid()._defs[4], moved, "Zelle 4 trägt jetzt den getauschten Würfel")

func test_das_raster_sieht_den_TAUSCH_obwohl_die_referenzen_bleiben() -> void:
	# Der Tausch schreibt per become IN die Vorrats-Instanz: die Referenzliste ist
	# danach byteweise dieselbe. Die Frische muß darum den INHALT sehen.
	await wait_frames(2)
	var before: String = view.grid().tiles[5].tooltip_text
	run.stash_die(DieDefinition.fixed(6, "Immer 6"), 0)
	assert_true(run.exchange_pending_die(0, 5))
	view.show_pool(view.title(), run.owned_pool, 6)
	await wait_frames(2)
	assert_ne(view.grid().tiles[5].tooltip_text, before,
		"die Kachel trägt den neuen Inhalt, nicht den alten")
	assert_eq(DiceRowView.eye_total(run.owned_pool[5]), 36, "es ist wirklich der Sechser")

func test_gleicher_inhalt_baut_das_teure_raster_NICHT_neu() -> void:
	await wait_frames(2)
	var tile: Button = view.grid().tiles[3]
	view.show_pool(view.title(), run.owned_pool, 6)
	await wait_frames(2)
	assert_eq(view.grid().tiles[3], tile, "dieselbe Belegung, dieselben Kacheln")

func test_das_raster_fuellt_seinen_bereich() -> void:
	await wait_frames(2)
	var host: Control = view.get_node("RasterHost")
	var grid := view.grid().get_global_rect()
	assert_gt(grid.size.x, host.size.x * 0.8, "es nimmt die Breite, die es bekommt")
	var band := view.size.x / DeckGlassView.UNIT_DIV * DeckGlassView.BLOCK_BAND_UNITS
	assert_almost_eq(grid.get_center().x, host.get_global_rect().get_center().x + band * 0.5, 4.0,
		"mittig rechts vom Band der Block-Nummern")
	assert_almost_eq(grid.get_center().y, host.get_global_rect().get_center().y, 4.0)

func test_der_gesaeumte_sitz_ist_das_aktuelle_ziel() -> void:
	# Im DAUER-Modus wählt der Zell-Tipp das Werkstatt-Ziel - und die Zelle trägt
	# dessen Gold-Saum.
	await wait_frames(2)
	view.show_pool("Tippen wählt das Werkstatt-Ziel", run.owned_pool, 6, 7)
	await wait_frames(2)
	assert_eq(view.target_index(), 7)
	assert_eq(view.grid()._highlights, [7], "genau diese Zelle ist gesäumt")

func test_ein_gewechselter_saum_baut_das_teure_raster_NICHT_neu() -> void:
	await wait_frames(2)
	view.show_pool(view.title(), run.owned_pool, 6, 2)
	await wait_frames(2)
	var tile: Button = view.grid().tiles[2]
	view.show_pool(view.title(), run.owned_pool, 6, 9)
	await wait_frames(2)
	assert_eq(view.grid().tiles[2], tile, "dieselben Kacheln, nur umgestylt")
	assert_eq(view.grid()._highlights, [9], "der Saum ist umgezogen")

func test_ohne_ziel_ist_keine_zelle_gesaeumt() -> void:
	await wait_frames(2)
	view.show_pool(view.title(), run.owned_pool, 6, 4)
	await wait_frames(2)
	view.show_pool(view.title(), run.owned_pool, 6, -1)
	await wait_frames(2)
	assert_eq(view.target_index(), -1)
	assert_eq(view.grid()._highlights, [], "der Saum ist fort")

func test_die_zellen_nennen_ihre_seele_im_tooltip() -> void:
	# Die Kachel sagt es selbst - dieselbe Auskunft wie an jedem anderen Raster.
	run.owned_pool[3].essence_id = Essence.NEON
	# Frisch aufgeschlagen: die Seele steht, bevor das Raster den Vorrat liest.
	var fresh := DeckGlassView.new()
	fresh.size = RECT
	add_child_autofree(fresh)
	fresh.visible = true
	fresh.show_pool("Wohin mit Probe?", run.owned_pool, 6)
	await wait_frames(2)
	assert_true(fresh.grid().tiles[3].tooltip_text.contains(
		Essence.by_id(Essence.NEON).display_name), "die Seele steht an der Kachel")

# --- Die LADUNG als FARBSTUFE ------------------------------------------------------
# Jede Kachel trägt ihre Ladung als Saum und Außenschein, durchgebrannte stehen
# dunkel mit gedimmtem Netz - so sortiert der Spieler den Vorrat nach Ladung, ohne
# jeden Würfel anzusehen.

func _box(index: int) -> StyleBoxFlat:
	return view.grid().tiles[index].get_theme_stylebox("normal")

## Ihr Band ist RESERVIERT, auch wenn sie schweigt - sonst spränge das Raster bei
## jedem Überfahren. Dafür sitzt das Raster HÖHER als die Fenstermitte.
func test_das_band_der_hinweis_zeile_bleibt_frei_und_hebt_das_raster() -> void:
	await wait_frames(2)
	var foot: Control = view.get_node("Hinweis")
	var host: Control = view.get_node("RasterHost")
	var u := view.size.x / DeckGlassView.UNIT_DIV
	assert_almost_eq(foot.position.y + foot.size.y,
		view.size.y - u * DeckGlassView.MARGIN_UNITS, 0.5, "sie steht am unteren Rand")
	assert_lte(host.position.y + host.size.y, foot.position.y + 0.5,
		"und das Raster endet über ihr")
	var grid := view.grid()
	var below := view.size.y - (host.position.y + grid.position.y + grid.size.y)
	assert_gte(below, u * (DeckGlassView.FOOT_UNITS + DeckGlassView.FOOT_GAP_UNITS) - 0.5,
		"unter dem Raster bleibt das ganze Band frei - um so viel sitzt es höher")

## Sie zeigt den Würfel bzw. die Seite, die ihr gereicht wird - und schweigt sonst.
func test_die_hinweis_zeile_traegt_was_ihr_gereicht_wird() -> void:
	await wait_frames(2)
	var band := view.info_band()
	assert_true(band.is_empty(), "ohne Zeiger schweigt sie")
	var die := DieDefinition.new()
	die.materials[0] = DieMaterial.GOLD
	view.set_info(die, 0)
	assert_eq(band.mode(), "face")
	assert_string_contains(band.plain_text(), DieMaterial.by_id(DieMaterial.GOLD).display_name)
	view.set_info(die)
	assert_true(band.is_empty(), "ein Würfel ohne Seele sagt nichts")
	view.set_info(null)
	assert_true(band.is_empty(), "leer heißt still")

## Und sie kommt aus dem RASTER: die Kachel unter dem Zeiger nennt Würfel und Seite.
func test_das_raster_beantwortet_den_zeiger_fuer_die_zeile() -> void:
	await wait_frames(2)
	var grid := view.grid()
	var at := grid.tiles[0].get_global_rect().get_center()
	assert_true(grid.info_at(at).has("def"), "die Kachel nennt ihren Würfel")
	assert_true(grid.info_at(Vector2(-100, -100)).is_empty(), "außerhalb des Rasters nichts")

## Der SCHIRM bleibt halb durchsichtig wie jeder andere - DECKEND ist allein der
## Grund unter der Hinweis-Zeile (Spieler-Wunsch 2026-09-11: der Vorrat darf
## durchschimmern, nur nicht durch den Text).
func test_nur_der_grund_der_hinweis_zeile_deckt() -> void:
	await wait_frames(2)
	var back: StyleBoxFlat = view.get_node("Schirm").get_theme_stylebox("panel")
	var foot_back: Panel = view.get_node("HinweisGrund")
	var solid: StyleBoxFlat = foot_back.get_theme_stylebox("panel")
	assert_lt(back.bg_color.a, 1.0, "der Schirm scheint durch")
	assert_eq(back.bg_color, TableScreen.window_style().bg_color,
		"und zwar in der Farbe jedes anderen Schirms")
	assert_eq(solid.bg_color.a, 1.0, "sein Zeilen-Grund deckt")
	assert_eq(solid.bg_color, TableScreen.BACKGROUND_COLOR.blend(TableScreen.FRAME_BG),
		"dieselbe Farbe, einmal über den Anzeige-Grund gemischt")

## Und er liegt WIRKLICH unter der Zeile: sie steht ganz in ihm.
func test_der_grund_traegt_die_ganze_zeile() -> void:
	await wait_frames(2)
	var foot_back: Panel = view.get_node("HinweisGrund")
	var foot: Control = view.get_node("Hinweis")
	assert_true(Rect2(foot_back.position, foot_back.size).encloses(
		Rect2(foot.position, foot.size)), "die Zeile liegt ganz auf ihrem Grund")
	assert_lt(foot_back.position.y, foot.position.y, "er beginnt über der Zeile")

## Er steht FREI: ringsum eingerückt wie der Rest des Schirms, an allen vier Ecken
## gerundet - er berührt weder Wand noch Boden (Spieler-Wunsch 2026-09-11).
func test_der_grund_steht_frei_und_ist_rundum_gerundet() -> void:
	await wait_frames(2)
	var foot_back: Panel = view.get_node("HinweisGrund")
	var margin := view.size.x / DeckGlassView.UNIT_DIV * DeckGlassView.MARGIN_UNITS
	assert_almost_eq(foot_back.position.x, margin, 0.5, "links eingerückt")
	assert_almost_eq(foot_back.position.x + foot_back.size.x, view.size.x - margin,
		0.5, "rechts ebenso")
	assert_almost_eq(foot_back.position.y + foot_back.size.y, view.size.y - margin,
		0.5, "und er endet über dem Boden")
	var style: StyleBoxFlat = foot_back.get_theme_stylebox("panel")
	assert_gt(style.corner_radius_top_left, 0, "oben links gerundet")
	assert_eq(style.corner_radius_top_right, style.corner_radius_top_left)
	assert_eq(style.corner_radius_bottom_left, style.corner_radius_top_left)
	assert_eq(style.corner_radius_bottom_right, style.corner_radius_top_left)

func test_jede_reihe_ist_ein_block_mit_nummer_und_breiter_fuge() -> void:
	await wait_frames(3)
	var grid := view.grid()
	var marks := view.block_marks()
	assert_eq(marks.size(), run.block_count(), "eine Nummer je Block")
	for r in marks.size():
		assert_eq(marks[r].text, str(r + 1))
		var first := grid.tiles[r * GameRun.BLOCK_SIZE].get_global_rect()
		var mark := marks[r].get_global_rect()
		assert_lte(mark.end.x, first.position.x + 0.5, "links neben der ersten Kachel")
		assert_almost_eq(mark.get_center().y, first.get_center().y, 3.0, "auf Höhe ihrer Reihe")
	var across := grid.tiles[1].get_global_rect().position.x - grid.tiles[0].get_global_rect().end.x
	var down := grid.tiles[6].get_global_rect().position.y - grid.tiles[0].get_global_rect().end.y
	assert_gt(down, across * 1.5, "die Fuge zwischen Blöcken ist breiter als die zwischen Würfeln")
	var host := grid.get_parent() as Control
	assert_lte(grid.get_global_rect().end.x, host.get_global_rect().end.x + 0.5, "das Raster bleibt im Bereich")
	assert_lte(grid.get_global_rect().end.y, host.get_global_rect().end.y + 0.5)

func test_ein_block_tausch_steht_im_raster() -> void:
	await wait_frames(2)
	var first := run.owned_pool[0]
	assert_true(run.swap_blocks(0, 2))
	view.show_pool(view.title(), run.owned_pool, 6)
	await wait_frames(2)
	assert_eq(view.grid()._defs[12], first, "der erste Würfel sitzt jetzt in Reihe 3")
