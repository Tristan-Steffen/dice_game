# scripts/ui/ — 2D-Fenster und Auskünfte im Tisch-Display

Alles, was im `SubViewport` des Tisches gemalt wird oder dort Rechtecke und Klicks trägt. Die `CLAUDE.md` der Wurzel nennt Regeln, Farben und Wörter, `scripts/table/CLAUDE.md` die Körper zu den Fenstern, `scripts/core/CLAUDE.md` die Buchungen.

## Grammatik der Fenster
- **Zwei Arten.** MALENDE Fenster: Hub-Seiten, Grube, Info-Schirme, Wett-Sitze, Raster. MELDENDE Fenster malen nichts: `ShopController`, `SecretShopView`, `StampStoreView`, `StationView`, `CircuitBoardView`, das Brett von `PressBenchView`. Sie sind die EINE Quelle des Grundrisses (`PARTS`, `layout`, `part_rect`) und reiner Zustände (`…_state`, `body_state`); den Körper aus `table/` stellt und schreibt scene_root je Bild.
- **`layout(…)` ist rein** (static, Rechteck hinein, Rechtecke heraus) und damit headless prüfbar. Wo ein Körper sitzt, hängt nie am Inhalt: ein neuer Text darf keinen Platz verrücken.
- **Gemeldet wird in DISPLAY-Pixeln** (`…_px`, `global_position`); Rechtecke ohne diesen Zusatz sind meist fenster-lokal. Einheit u je Fenster = Breite / 100 oder eine eigene Teilung; `WorkshopView` und `PressBenchView` teilen die des Streifens.
- **Der Zeiger liegt auf dem TISCH**: ein `mouse_entered` erreicht 3D-nahe Flächen nie oder bleibt hängen. Hover wird darum je Bild GEFRAGT (`hit_at`, `face_at`, `hover_at`, `info_at`), und Schreiber sind schlüssel-geschützt: nur der Wechsel baut.
- **Klicks**: `scene_root._screen_forwards_pixel` fragt, `TableScreen.window_takes_pixel` entscheidet: Bewegungen gehen über die ganze Fläche, Klicks von fern nur auf ein echtes Bedienteil. Unsichtbare Bedienteile baut `CasinoStyle.ghost_button`. Rechtsklicks werden nie weitergereicht.
- **Buchen**: Fenster ändern den Lauf nur über `GameRun`-Methoden. `ShopController`, `SecretShopView` und `SideBetPanel` buchen selbst und melden VOR der Buchung, was gleich fliegt (`charm_purchasing`, `offer_buying`, `bet_selected`); alle übrigen melden nur, und scene_root bucht.

## Styling (`CasinoStyle`)
- EINE Quelle für Farben, Knöpfe, Kästen und Labels: `style_button`, `style_primary_button` (der EINE gefüllte Knopf einer Seite), `flat_box`, `label`, `rail`, `contract_tier_color`, `margin_color` (Ampel des Schnitts), `DEAL_BONUS`/`DEAL_MALUS`. Stahl-Knöpfe: `HubView.make_steel_button`/`style_steel_button`. `LEXIKON_LINK` ist mit Absicht LDR: BBCode-Hex kennt kein HDR.
- Stempel-Farben: `StampStoreView.pack_tint` (Sorte, nach Größe entsättigt) und `card_pack_tint` (Paket).
- **Schrift wird GEMESSEN, nie getippt**: Text bricht um oder steigt eine Leiter hinab, bis er ungeschnitten paßt. Umbruchhöhe liefert `ShopController.wrapped_height` (mit Zeilenabstand). Umbruch und `clip_text` VOR dem Maß setzen, sonst klemmt die Mindestgröße das Label hoch. Wo feste Texte hineinmüssen (Wetten, Mali, Schaltungen), schickt ein Test den ganzen Katalog durch.
- `EffectText.colorize(label)` legt über einen Wirkungstext eine Überlagerung, die Krit-, Mult- und Basis-Phrasen in ihrer Wertungsfarbe zeigt; das Label bleibt Maß und Quelle. Test `test/integration/test_effect_text.gd`.
- Das Zeichen ⚡ kennt die Würfel-Schrift nicht (es käme als buntes Emoji): der Hub zeichnet einen Blitz (`HubView.HubGlyph`), Karten schreiben „Energie“.
- Gezeichnete Zeichen haben je EINE Quelle: `CircuitIconView` (Schaltung: Leiterbahn, Kartusche, Hub), `DealIconView` (Klausel nach ihrem Tag), `DieNetView` (Rune, Veredelung). Die Farbe je Paketsorte steht in `PackIconRenderer.COLORS`.

## Der Hub (`HubView`, liegt in `scripts/table/hub_view.gd`)
- **EINE Seite oder Home, nie beides.** `attach_panel` hängt eine Seite an; wer sichtbar wird, verdrängt die anderen, verdrängte kehren beim Schließen zurück (zuletzt verdrängt, zuerst zurück). Eine Seite, die im verdrängten Zustand schließt, MUSS `forget_page` rufen, sonst kommt sie als totes Standbild wieder. `reset_pages` ist der harte Reset.
- Seitenwechsel laufen über `fade_page_in`/`fade_page_out`. Mit `on_hidden` übernimmt der Aufrufer das Einblenden (`fade_current_in`): „Neues Spiel“ baut den Lauf im dunklen Moment auf, sonst säße der Ruck in einer Blende.
- **Rangfolge**: Titel und Lexikon schlagen alles (`scene_root._hub_page_blocked`), dann die ÖFFNUNG, dann die LEITERBAHN, dann Home. Die AUSZAHLUNG steht in `Phase.PAYOUT`, das LÖTEN folgt auf sie. Jede Seite hat EINEN Abgleich je Bild (`_sync_opening_page`, `_sync_path_page`).
- **Home**: oben das HAND-BAND (`hand_band`) mit Kopfzeile „Akt a · Runde r/6“, Geld, Energie und `RoundHeroView` (Punkte / Blind, Vertrag, je wirkende Klausel eine Zeile, Bonus grün, Malus rot). Darunter `stage_rects()`: die RUNDEN-LEITER des Akts (`BlockStripView`, Balken gegen die Blind-Linie, Boss rot), daneben die Schaltung der laufenden Runde (`set_round_circuit`), am Fuß die LAUFWERTE.
- Liegt ein Wurf, weicht der Stand im Band der NEUWURF-AUSKUNFT (`set_reroll`, leer = fort; `RoundHeroView.set_score_shown`).
- **Laufwerte** (`RunValuesGrid`): höchstens vier Kacheln, eine erst, wenn sie etwas sagt (Schnitt, Wettlauf, beste Hand, Fumbles). Die Liste liefert `scene_root._run_value_entries`, das Rad rollt sie (`wheel_at`).
- Debug-Einträge stehen im eigenen Menü, nur in Debug-Builds: `DebugPartsView` (Module, `run.stash_part`) und `DebugStationsView` (Stationen) öffnen als Liste über der Seite. `set_page_debug` hält den Debug-Knopf über der Leiterbahn erreichbar.
- Tests `test/unit/test_hub_view.gd`, `test/integration/test_block_strip_view.gd`, `test/integration/test_opening_page_priority.gd`; Proben `tools/godot_hub_page_probe.gd`, `tools/godot_hand_band_probe.gd`.

## Titel (`TitleView`)
- EINE Hub-Seite für Startbild, Pausenmenü, Einstellungen, Credits und Spielende (`Card`). `_home_card` ist das Ziel von `go_back()`: nach einer Niederlage das Ergebnis, nicht das Menü.
- `CameraRig.Mode.TITLE` schaut senkrecht ohne Tilt (`TITLE_BASIS`, `title_distance`). Spiegelungen sind dort aus (`ScreenReflection.set_enabled`), sonst geistern Würfel über dem Menü.
- Beim Start läuft das normale Setup, der Titel öffnet darüber; „Neues Spiel“ setzt zurück und fährt `reveal_table()`. Escape und der Menü-Eintrag schalten um (`scene_root._toggle_title`), nur in Ruhephasen (`_can_open_title`).
- Einstellungen meldet die Ansicht nur (`settings_changed`), scene_root wendet an und sichert.

## Lexikon (`Lexikon`, `LexikonView`)
- `Lexikon` (static) baut die Einträge: handgeschriebene Begriffe plus je Charm, Essenz, Material, Rune, Gravur, Klausel, Modul, Schaltung und Station einen aus den data-Katalogen. Quelltexte bleiben unmarkiert; `linkify` macht bekannte Wortformen beim Rendern zu Verweisen. Es wohnt in ui/, weil der Verweis die Farbe aus `CasinoStyle` trägt.
- Der Matcher nimmt die längste Form zuerst. Der Bindestrich ist KEINE Wortgrenze („Gold-Seite“ soll Gold treffen), darum brauchen Komposita eigene Zeilen in der Formenliste. Bei Namenskollision gewinnt der zuerst Eingetragene.
- `LexikonView` ist die Hub-Seite: zugeklappter Index nach Kategorien und Eintragskarte mit Historie (`go_back`). `scene_root.open_lexikon(id)` merkt sich die Station, `_close_lexikon` fliegt dorthin zurück, aber nur, wenn die Kamera noch am Hub steht. Wer wegfährt, schließt es hart.
- **Klickbar sind Verweise nur im Lexikon selbst.** `LexikonText` (Wort-Labels mit Klick und `HintCard`) ist fertig, aber nirgends eingebaut; wer Verweise in eine Tisch-Auskunft will, nimmt ihn und kein `RichTextLabel`: dessen Link-Hover springt bei weitergereichten Ereignissen nie an.
- Tests `test/unit/test_lexikon.gd` (hält Begriffsliste und Ziel-Ids), `test/unit/test_lexikon_text.gd`, `test/integration/test_lexikon_view.gd`. `CharmLibraryView` ist die eigene Charm-Liste mit drehbarem Modell (`CharmThumb`).

## Leiterbahn (`PathMapView`, Plan `docs/plan_leiterbahn.md`)
- Liest nur `GameRun.path_view_state()` und `circuit_board_state()`, meldet `node_selected`/`node_signed`/`solder_chosen`. `_on_path_signed` bucht `take_path` über die EINE Unterschrift `_sign_round`, `_on_solder_chosen` lötet. Die offene Seite zieht nach, sobald sich der View-State ändert; Modi `MODE_PATH`, `MODE_SOLDER`.
- **Text nur an der Wahl** (gegen Überladung): Name und Malus-Text tragen nur die KARTEN der laufenden Runde (`is_card`). FELDER voraus (`is_field`) zeigen Zeichen und Namen des Bonus und vom Malus nur die STÄRKE als drei Balken (`malus_level`, Stufe des Malus, nicht der Bahn). Vergangenes und Unerreichbares ist nur ein Zeichen.
- Den Malus-Text nennt erst seine Runde (`malus_known`); das Info-Feld verschweigt voraus auch den Blind danach, denn daran ließe er sich ablesen.
- Die überfahrene bzw. gewählte Karte (`focus_lane`) läßt ihren Weg voraus leuchten (`route`, `node_alpha`, `trace_style`), ohne Neubau.
- **Info-Feld in zwei Hälften**: links grün der Bonus, rechts rot der Malus, je mit Dauer, WERT, Klartext und RECHNUNG des Laufs. `info_parts()` sind die reinen Werte. Die Worte stehen in `PathEffectText` (ein Test verlangt je Schaltung und je Malus einen passenden Eintrag), die Zahlen in `GameRun.path_calc`.
- Schrift: `node_text_plan`, `field_text_plan`, `half_plan` sind die EINEN Rechnungen: ein Grad für alle, zu lang bricht zweizeilig, nie unter `NODE_FONT_MIN`/`MALUS_FONT_MIN`.
- `CircuitBoardView` meldet den Grundriß des SCHALTFELDS (`PARTS`, Sockel R1–R5 für den Akt, B1–B4 dauerhaft, `socket_at`, `socket_info`).
- Tests `test/integration/test_path_map_view.gd`, `test/integration/test_circuit_board_view.gd`; Proben `tools/godot_path_map_probe.gd`, `tools/godot_circuit_board_probe.gd`.

## Boss-Konditionen in der Grube (`RouteChoiceView`)
- Nur in der Boss-Runde: drei Karten auf dem Grubenboden mit Seele, Malus und Blind, aus `GameRun.route_view_state()`, aufgeschlagen beim Grubenzoom, solange `route_pending`. Ein Klick WÄHLT (Gold-Saum, `route_selected`), „Unterschreiben“ steht an der gewählten Karte und meldet `route_signed` → `_on_deal_signed` → `take_route`.
- EIN Schriftgrad für alle Karten der Auslage, die vollste bestimmt ihn. Die Auslage ist Gruben-Mobiliar: verläßt die Kamera die Grube, geht sie mit und kommt beim nächsten Zoom wieder. Test `test/integration/test_route_choice_view.gd`.

## Auskunft in der Grube
- **Knöpfe** (`scene_root._sync_pit_decision` → `TableScreen.set_pit_decision`): „Nehmen · N“ und „Neuwurf (n) · X %“ in der Farbe des Fumble-Risikos (`RerollPanelView.STEP_COLORS`, Schwellen `RerollOdds.RISK_BOUNDS`), darunter die Neuwurf-Regel (`set_pit_rule`), oben links „HAND k / n“ (`set_pit_hand`).
- Über „Neuwurf“ leuchten die Würfel, die er werfen würde (`_sync_reroll_marks`); gemessen über `_screen_pixel`, nicht `is_hovered()`, denn das hört kein Verlassen der Anzeige.
- **NEUWURF-AUSKUNFT** (`RerollPanelView`): Matrix ungehaltene Würfel × End-Ziffer, gehaltene Ziffern gold; mit `risk_only` die Leiste des Risikos. `RerollOdds` (core/) rechnet mit der echten Fumble-Regel, bis 216 Ausgänge vollständig, sonst Stichproben („~“), in Scheiben je Bild. Mit Anker steht vor dem ersten Neuwurf „Anker schützt“.
- **Kombi-Chips bleiben neutral** und nennen immer nur Grundwert × Mult, nie Punkte; Farbe trägt nur die gewählte (`_sync_combo_options`). Die Vorschau nennt Basis SAMT Augen (`DiceScoring.base_and_mult`).
- Der überfahrene Grubenwürfel zeigt sein Netz (`TableScreen.set_pit_die`) und darunter EINE Zeile (`set_pit_die_info`, `DieInfoBand` in der Fassung `LINE`): Würfel = Seele, Zelle = Seite.
- Tests `test/integration/test_reroll_panel_view.gd`, `test/unit/test_reroll_odds.gd`.

## Der Rückblick (`LogView`, `RoundLog`)
- `RoundLog` (core/) schreibt je Wurf, Nehmen und Fumble der laufenden Runde einen Eintrag; `LogView` zeigt die LISTE auf dem ganzen Grubenboden, nach der Wahl nur die schmale LEISTE, damit der posierte Tisch frei liegt. Pfeile springen je Trigger. Offen nur zwischen zwei Händen (`scene_root._log_can_open`), das Verlassen der Grube schließt samt Wiederherstellung.
- **Nie wird in `GameRun` geschrieben**: seine Setter lösen Zeremonien aus. Der Modus malt nur die Anzeigen (`_log_apply_display`); `log_open` ist das eine Bit, das alle Schreiber je Bild schweigen läßt, die Phase bleibt `IDLE`. Ein neuer Anzeige-Schreiber in scene_root muß es fragen.
- Aufgezeichnet werden Anzeigewerte und KOPIEN der Würfel samt Seiten-Index (`RoundLog.pit_slot_record`), nie nur der Augenwert: Material und Rune hängen an der Seite, und Würfel wachsen mitten in der Runde.
- Die Schritte kommen aus der Aufschlüsselung (`RoundLog.flatten`, in der Reihenfolge der Zähl-Animation). Jeder trägt seine fertigen Stände, darum ist `_log_render_cursor` ein idempotenter Maler und der Cursor darf rückwärts springen. Charm-Plätze stehen im Eintrag, der lebende Lauf wird nie gefragt.
- Posiert wird hart, ohne Tween. Beim Öffnen spiegelt `_log_snapshot_live_pit` die Grube mit den Würfel-REFERENZEN, beim Schließen kehren dieselben Instanzen zurück: die Grube muß mit dem Vorrat verbunden bleiben. Tests `test/unit/test_round_log.gd`, `test/integration/test_log_view.gd`.

## Die Auszahlungs-Seite (`PayoutLedgerView`)
- Zeigt, WODURCH die Runde Geld bringt, und zählt live mit. **Sie kennt `GameRun` nicht**: scene_root meldet neben jeder bestehenden Buchung, nie statt ihrer (`_ledger_money`, `_ledger_energy`, beide nur in `Phase.PAYOUT`).
- Eine Zeile entsteht bei ihrer ERSTEN Meldung, jede weitere tickt sie hoch; Nullbeträge legen nichts an. Energie steht getrennt und zählt nie in die Summe. Wett-Zeilen tragen als `note` ihre Bedingung (`SideBet.description`), hier wird nichts neu formuliert.
- **Takt** (`scene_root._on_round_complete`): Wetten aufdecken und ALLES daran buchen (`_resolve_side_bets`; Zinsen und Speicherraum rechnen danach) → Geld der Runde → Rundenende-Charms von links nach rechts → Geld- und Energie-Wetten einzeln → Waren-Wetten alle zugleich → Deal-Zeilen wischen → in der Boss-Runde die Seelen-Karte → Kamera zum Hub und HALT → Ablage sinkt, Ziel-Lichter starten → Seite blendet aus → nach der Boss-Runde LÖTEN → Laden.
- **Der HALT pollt** (`cashout_requested` mit Phasen-Guard), kein nacktes Signal-await: ein Reset darf nicht auf etwas warten, das nie kommt. Nach jedem `await` der Zeremonie wird die Phase neu geprüft. Das Ausblenden wird ABGEWARTET, sonst stünde die Seite in der Rückkehr-Liste des Hubs.
- **Die ABLAGE**: nur WARE (Stempel, Modul) liegt körperlich auf der Seite, Geld und Energie sind Zeilen (`_payout_body_wanted`). `set_plots` meldet die Namen; `payout_platform`/`payout_cells` sind reine Funktionen aus Seitengröße und Anzahl und liegen über der Spalte, keine neue Zeile verrückt sie. Gemalt werden nur die Namen, gleiche Stempel-Gewinne sammeln sich in einer Zeile (`Pack.amount_phrase`).
- Gewonnene Stempel bleiben bis zum Kassieren zurückgehalten: `_withhold_payout_packs` läuft im selben synchronen Zug wie die Buchung, damit nichts im Lager aufblitzt. `_drop_payout_bodies` ist der EINE harte Weg und landet Zurückgehaltenes sofort. Test `test/integration/test_payout_ledger_view.gd`.

## Die Theke: Regal und Schubfächer (Plan `docs/plan_laden_theke.md`)
- EIN Bauteil, zwei Fenster auf demselben Rechteck. `SecretShopView.PARTS` (Welt-Maße, `layout_rect`) ist die EINE Quelle des Grundrisses, `ShopController` rechnet damit. Gemalt wird nichts; die Körper sind `SecretShopBody` und `ShopPlaceBody`.
- **Regal** (`ShopController`, Geld): drei Charms, vier Paket-Plätze auf festen Bahnen (`GameRun.SHOP_PACK_LANES`: Stempel, Stempel, Seelen, Module). Die Auslage ist EIN `spread` aus `ShopStock.roll` (core/). Je Platz ein Schild (`place_sign`, `charm_sign`). EIN Kaufweg `buy_pack(seat)`, EIN Melder `shop_pack_purchased` vor dem Neuaufbau; Pakete sind damit schon geöffnet, Module warten in `pending_parts`. Am vollen Lager sind Stempel, Stempel- und Seelen-Pakete gesperrt.
- **Tasten** (`press_key`): NACHSCHUB (`restock`, nur vorwärts, `next_restock_fee` steigt je Nachschub), SPERRE (`sortiment_locked`: `open()` würfelt dann nichts), FERTIG (`close`).
- **Offen** (`set_selling`, gefragt je Bild aus `_shop_selling()`): im Laden und im Vorlauf der nächsten Runde bis zur Unterschrift. `_on_shop_closed` zieht die Runde nur aus `Phase.SHOP` weiter; ein zweites FERTIG fährt bloß zur Grube.
- **Unter der Theke** (`SecretShopView`, Energie): drei Fächer, Fach i = Angebot i. `bay_state`, `bay_info`, `reroll_state`; jedes würfelt für sich neu (`reroll_offer`), auch ein verkauftes. Die Neuwurf-Taste fährt mit der Nase (`reroll_rect`). Verkauft immer, außer in Runde 1 (`held_back`).
- **INFO-DISPLAY** (`SecretShopInfoView`, eigener SubViewport auf dem schrägen Schirm) spricht für JEDE Ware beider Fenster; EIN Schreiber `scene_root._sync_secret_info`: Ware unter dem Zeiger, sonst die Ruhe-Zeilen samt Wett-Ergebnis (`idle_info`, `bet_notice`). Über dem Display hält die Auskunft, sonst verweilt sie `SECRET_INFO_LINGER`, damit der Zeiger hinaufwandern kann.
- Tests `test/integration/test_shop_controller.gd`, `test/integration/test_secret_shop_view.gd`, `test/unit/test_shop_stock.gd`; Proben `tools/godot_shop_counter_probe.gd`, `tools/godot_secret_shop_probe.gd`.

## Die Paket-Öffnung im Hub (`PackChoiceView`, Plan `docs/plan_oeffnung_im_hub.md`)
- Für Stempel- und Seelen-Pakete: drei Optionen, eine Wahl; ein neuer Tipp löst die alte ab (`toggle`). Gebucht ist die Auswahl längst (`GameRun.pending_pack_choices`), das Fenster sammelt nur und meldet `confirmed`/`reshuffle_requested`.
- Ein Tisch-Fenster (`TableScreen.opening_window`) auf dem Rechteck des Hubs; der Platzhalter `opening_page` trägt die Eine-Seite-Regel, sein Alpha wird auf das Fenster gespiegelt.
- Die Öffnung schlägt jede Hub-Seite außer Titel und Lexikon (`_hub_page_blocked` → harter Weg `_settle_pack_openings`; die Auswahl bleibt in `GameRun` und öffnet neu). Ihr Kamera-Rahmen ist temporär, ohne Moduswechsel (`_card_opening_frame_px`, `_leave_opening_frame`). Geöffnet wird nur, wenn `_pack_opening_ready()`; mehrere folgen nacheinander.
- Je Bucht (`tray_layout`, rein): oben der DRUCK der Form im Raster `GRID` in voller Würfelkante (`option_cells`), darunter das BETT des quer liegenden Riegels (`bed_rects_px`, Maß `bed_px` aus `StampStick`), dann das Schild. Raster und Bett schrumpfen nie, nur Luft und Ränder. Die Riegel stellt scene_root, sie erscheinen versetzt (`PACK_FAB_STAGGER`).
- Wählen geht erst, wenn die Optionen liegen (`options_landed`, idempotent). Das Display schreibt allein `_refresh_info`: überfahrene Zelle > Option > Ruhe-Tafel; `magazin_line` nennt, wie viele Stempel der Sorte das Lager hält.
- Bestätigt fliegt DERSELBE Riegel ins Lager (`_on_pack_choice_confirmed` → `_carry_choice_card`).
- Tests `test/integration/test_pack_choice_view.gd`, `test/unit/test_pack_choice.gd`; Probe `tools/godot_hub_opening_probe.gd`.

## Module: Einbau und Umstecken (Fenster in scene_root, Text in `TableScreen`)
- **Der EINBAU ist MODAL, gerechnet, kein Bit**: `scene_root._part_install_forced()` = ein Teil wartet, keine Zeremonie, kein Titel, Rückblick, Raster und keine Öffnung, und `GameRun.can_install_pending(editable)`. Ohne freien Platz außerhalb des Bearbeitungs-Fensters wartet das Teil, statt den Spieler festzuhalten.
- `_sync_part_install` (je Bild): Plätze atmen, Kopfzeile über den Chips (`show_install_banner`), temporärer Rahmen; wer mitten im Einbau wegfährt, wird nachgerahmt und kehrt danach dorthin zurück.
- **Einzelmodule** (Wette, Schwarzmarkt) liegen IN DER HAND (`install_ghost`) und fahren beim Tipp ein (`_seat_install_ghost`). **Paket-Module** liegen als Reihe in der Wurfgrube (`_pit_install_mode`): Zug oder Tipp-dann-Platz, `install_pending_part_at`; ist die eine Wahl vergeben, verfallen die übrigen. Ein Zug zurück in den Beutel verwirft (`discard_pending_part`).
- Belegte Plätze nehmen nur im Bearbeitungs-Fenster (`not _dice_editing_locked()`). Ein Paket-Modul VERNICHTET das verdrängte (die Kopfzeile nennt es vorher), ein Einzelmodul macht es zum nächsten Einbau. Harter Weg `_settle_part_install_hard`.
- **Umstecken** per Zug, nur an der KOMBINATIONEN-Station (`_part_moves_live`), bucht `run.move_part` (belegt = Tausch); `_drop_part_drag` ist der EINE Abbruch.

## Die Werkstatt als Kette (`WorkshopView`)
- `drum_layout(pool, die_edge, u, pit_floor, rise, right_edge)` rechnet die GANZE Kette rein: Bank (`PressBenchView.layout`) rechts am Vorrat, Matrix unter dem Vorrat, Lager spaltengenau unter dem Brett, rechts die Spalte Tasten / Info-Schirm / Stations-Bucht. Matrix, Lager und Bucht enden auf der Außenkante des Hub-Rahmens (`pit_floor`); die Bucht ist so hoch wie das Lager, der Info-Schirm füllt den Rest darüber. Zellen und Riegel schrumpfen nie.
- Das Fenster trägt Lager und Station, reicht Klicks an die Bank weiter und hält, was unterwegs ist: `expect_pack_delivery(uid)` VOR dem Licht, `deliver_pack(uid)` bei der Landung, `set_homing` für Heimflüge, `absent_uids()` = Plätze ohne Körper. Ein zurückgehaltener Stempel behält seinen Platz.
- `slot_pack(uid)` ist der EINE Lager-Tipp: in die Station, wenn dort ein Schlitz scharf ist, sonst in den nächsten Leser.
- Gesperrt ab der Unterschrift und während der Zeremonie (`store_locked`; `scene_root._sync_editing_lock` bei jedem Phasenwechsel). `hit_rects()` nennt nur Bedienteile, der Grund dazwischen gehört der Navigation. Test `test/unit/test_workshop_drum_layout.gd`.

## Die Prägebank (`PressBenchView`, Pläne `docs/plan_block_brett.md`, `docs/plan_stempel_riegel.md`)
- **Brett**: sechs Spalten = Würfel des Blocks, Reihe r = Seite `DieNet.LINE[r]`, darüber je Spalte Fassung der Seele und Nummernschild. Gezeichnet wird davon nichts: die Würfel sind `DieBloom`, der Sockel `PressBenchBody`; die Bank meldet je Spalte `bay_state(slot)` (gezeigter Würfel, geänderte Seiten, `pins`, `ghost`, `flash`, `linked`, Seelen-Vorschau), scene_root schreibt die Platten daraus (`_sync_bench_plates`).
- **Leser**: `pick_up(uid)` steckt in den ersten freien (`READERS`), voll heißt `deny("readers")`. Der zuletzt gesteckte ist AKTIV (`active_uid`), sein Geist folgt dem Zeiger; gesteckt ohne Lage ist `SEAT_READER` und fehlt im Plan. `readers()` hält die Zuordnung stabil, `reader_state(k)` ist die Anzeige.
- **Gesten**: Klick aufs Brett heftet (`dock_held`), Klick auf Leser oder Abdruck aktiviert wieder (`activate`), Rechtsklick über einem Leser wirft aus (`eject`), sonst dreht er; das Rad dreht auch. Eine SEELE heftet ein Klick irgendwo in ihrer Spalte, die ERDUNGSKLEMME steckt ohne Lage.
- **Das Brett zeigt immer das ERGEBNIS** (`_preview` über `GameRun.press_preview`): alle Heftungen samt gültigem Geist; über einem gehefteten Stempel nur ihn (`focus_uid`). Abdrücke dürfen sich überlappen, gebucht wird in Planfolge. `check_pins` (nach `pool_changed`) schickt einen Stempel heim, unter dem jetzt ein anderer Würfel liegt.
- `plan()` trägt erst Brett, dann Seelen, dann die Klemme, zuletzt die Stempel des ENTLADERS (`set_discharge_uids`); die belegen keinen Leser. Die Bank selbst entlädt nicht.
- **PRÄGEN**: `request_press` merkt den Stand davor und meldet `press_requested`; scene_root bucht `press_cards` und ruft `play_steps`. Die Anzeige hält den alten Stand bis zum Einschlag (`struck`, `soul_struck`), ein Klick springt ans Ende (`skip`).
- **ENDZIFFER** (`set_digits`) ist reine Anzeige auf Kopien (`digit_copy`).
- Der harte Weg ist `clear()` ohne Meldungen, die Körper räumt scene_root.
- Tests `test/integration/test_press_bench_view.gd`, `test/integration/test_reader_soul_and_clamp.gd`; Proben `tools/godot_press_bench_game_probe.gd`, `tools/godot_block_board_probe.gd`.

## Die Ziffern-Matrix (`BlockSummaryView`)
- Je Würfel eine SPALTE wie auf dem Brett, je End-Ziffer eine Zeile, rechts die Summe, darunter Augen, häufigste Ziffer, Seelen/Material/Runen. `show_block` ist der EINE Schreiber; die Rechnung steht statisch in `BlockCardView`. Der Kopf nennt echte Würfelnummern (`first_number`: Block 2 zeigt 7–12).
- `PressBenchView.peek_block(row)` läßt sie den Block zeigen, den der Zeiger im Vorrat überfährt (Würfel oder Nummernschild, `scene_root._pool_hover_block`); sonst zeigt sie die Bank (`matrix_row`).
- **Die VERBINDUNG Matrix ⇄ Brett**: der Zeiger über einer Matrix-Zelle läßt auf dem Brett alle Seiten dieses Würfels mit dieser End-Ziffer leuchten (`bay_state`["linked"], Saum und Ziffer in `scene_root.BENCH_LINK_TINT`, Hub wie der Geist); der Zeiger über einer Platte rahmt ihre Matrix-Zelle (`BlockSummaryView.cell_hovered`). EIN Zustand in `PressBenchView._follow_link`, `clear_link` löst ihn. Gerechnet wird am gezeigten (ERGEBNIS-)Stand; still in der Zeremonie und wenn die Matrix einen fremden Block zeigt. Probe `tools/godot_matrix_link_probe.gd`.
- Wahl und Kandidat (`pick`, `candidate`, Gold geht, Grün kommt) kann die Ansicht noch, im Spiel reicht sie niemand. Tests `test/integration/test_block_summary_view.gd`, `test/unit/test_block_card_view.gd`.

## Das Lager (`StampStoreView`)
- Festes Raster `ROWS` × `COLS` GEMEINSAMER Plätze, lückenlos nach Sorte, dann Liste (`order_of`), ohne Rollen. Ein Test hält es gleich `GameRun.STORE_CAPACITY`; wer das eine ändert, ändert beide. Die Spalte ist die Brett-Spalte (`COL_PITCH`).
- Es rechnet und meldet: `slot_state(row, col)`, `slot_of`, `uid_at`, `pack_anchor_px` (wohin ein Liefer-Licht fliegt), `arrival_anchor_px` (Platz einer noch nicht gelagerten Lieferung). Der Tipp meldet `stamp_pressed`. Wartende Lieferungen stehen in `GameRun.store_waiting`, der Info-Schirm nennt sie.
- **Die EINE Ankunft** ist `scene_root._land_pack_in_store`, egal wer liefert; `_fly_pack_to_store` ist der Helfer von außen.
- `StampShapeView` ist die reine Daten-Seite einer Stempel-Fläche (`face_of`, `soul_of`, `soul_glow`, `cell_hint`), gemalt wird dort nichts. Tests `test/integration/test_stamp_store_view.gd`, `test/integration/test_stamp_shape_view.gd`.

## Die Station (`StationView`, Plan `docs/plan_stationen.md`)
- Kind der `WorkshopView` auf der Bucht. `layout(bay, cell, count)` ist hochkant: Schild, Schirm über die volle Breite, unten der Bedienteil nach der Schlitzzahl (`zone_world`); ein Riegel paßt immer in voller Größe. Ohne Station trägt sie das Schild „AB RUNDE 4“.
- `arm(k)` macht einen freien Schlitz zum Ziel des nächsten Lager-Tipps (`is_tap_target`), `put`/`eject` stecken und werfen aus; `set_station` wirft beim Wechsel alles aus (`slot_ejected`), `clear` ist der harte Weg. Was hier steckt, fehlt im Lager. Wechselt die Belegung, verfällt die Wahl (`reset_choice`).
- **Vorschau und Buchung**: `WorkshopView.sync_station_preview()` holt je Bild `GameRun.station_preview`; die Taste ist nur scharf, wenn die Handlung gültig ist (`key_enabled`). `action_arg()` ist das Argument beider Wege (Wandler, Formfräse, Seelenschmiede). Gebucht wird in `scene_root._on_station_key` über `station_book`.
- Der Schirm zeigt höchstens drei kurze Zeilen (`screen_lines`), dazu Optionen bzw. das Fräs-Raster als anklickbare Felder (`screen_items`). Den Preis trägt die TASTE (`price_text`), den Grund einer Ablehnung `REFUSALS`.
- Der ENTLADER ist nur Anzeige: seine Stempel entladen mit PRÄGEN, `hold_station` hält sie bis zum Ende der Zeremonie, `GameRun.discharge_refusal` weist Seelen und Sonderstempel ab. Die SEELENSCHMIEDE hat keine Schlitze: ein Klick auf eine Spalte der Bank (`socket_pressed`) wählt den Würfel (`set_soul_target`).
- Tests `test/integration/test_station_view.gd`, `test/unit/test_station_actions.gd`; Proben `tools/godot_station_probe.gd`, `tools/godot_station_actions_probe.gd`.

## INFO-SCHIRM und Auskunft-Karten
- **INFO-SCHIRM der Werkstatt** (`WorkshopInfoView`, Kind der Bank: `show_die_info`, `show_text_info`, `show_soul_compare`, `show_idle_info`; je Bild aus `scene_root._write_press_bench_hint`): Stempel unter dem Zeiger oder in der Hand > Seelen-Vergleich > Bank-Seite > Bank- oder Vorrats-Würfel > nächster Schritt.
- **SEITEN-AUSKUNFT** (`FaceCardView`, `WorkshopInfoView.set_die(def, face)`): Zahl, Material auf seiner gebackenen Würfelseite (`assets/textures/ui/face_cards/`, nach einer Material-Änderung neu backen mit `tools/godot_face_material_probe.gd` und `--import`), je Rune ein Streifen. Jeder Wert steht in der Farbe seiner Wertungsart (`kind_color`); `MATERIAL_EFFECTS`/`RUNE_EFFECTS` brauchen je Material und Rune einen Eintrag (Test).
- **WÜRFEL-AUSKUNFT** (`DieCardView`, ohne Seite): Seele als Element-Kachel, die Seiten nach End-Ziffer gruppiert, Summe und Schnitt. `show_compare` stellt zwei Stände in EINE Karte (Seelen-Karte, Seelenschmiede: `set_compare`, darunter rot, welche Seele weicht).
- Beide Karten legen ihre Fächer als ZEILEN, sobald sie höher als breit sind (`tall()`), im INFO-DISPLAY der Theke als Spalten. `show_face` bzw. `show_die`/`show_compare` sind die einzigen Schreiber.
- **`DieInfoBand`** ist die schmale Auskunft mit festen Plätzen: `LINE` in der Grube, `ROWS` als Rückfall im Info-Schirm, dazu der Fuß des Rasters. Ohne Seele schweigt sie über den Würfel.
- `HintCard` ist die geteilte Hover-Karte (Klausel-Zeilen, Laufwerte); sie muß Kind ihrer Bühne sein, ihre Lage ist bühnenrelativ.
- Tests `test/integration/test_face_card_view.gd`, `test/integration/test_die_card_view.gd`, `test/unit/test_die_info_band.gd`, `test/unit/test_workshop_info_view.gd`; Proben `tools/godot_info_rows_probe.gd`, `tools/godot_face_card_probe.gd`.

## Würfelnetze (`DieNetView`)
- Das aufgeklappte Kreuz ist die EINE flache Darstellung eines Würfels (Grube, Raster, INFO-DISPLAY); die Lage der Zellen kommt aus `DieNet` (data/). Zellfarbe = Material, Saum = Essenzglühen, Gold = Seite oben; in freien Kreuz-Ecken Seelen-Raute (`EDGE`) und Augensumme (`total_badge`), Veredelung als Plakette, Runen über die volle Zelle (`rune_glyphs`).
- **Jede Zelle ist eine PLATTE mit der Ziffer darin**: eine Zelle, die selbst ein `Label` ist, klemmt sich am Mindestmaß der Schrift hochkant. `write_value` schreibt Zahlen ab vier Stellen zweiteilig; Farb-Overrides des Labels VORHER setzen, die Größe erbt sie.
- Netze animieren NICHT (30 Würfel mal sechs Runen wären bis zu 180 neu gemalte Controls je Bild); allein die Grubenkarte läßt gefeuerte Runen aufblitzen.
- `hint_for(def, face)` ist die Textquelle einer Zelle in Worten. `DiceRowView.eye_total` ist die geteilte Augensumme. Tests `test/integration/test_die_net_view.gd`, `test/unit/test_dice_grid_view.gd`.

## Das Raster des Vorrats (`DeckGlassView`, GLAS-ANSICHT)
- Ein DOPPELKLICK aufs Pool-Feld versenkt den Vorrat, der Gruben-Schirm fährt zu, und darauf liegt das Netz-Raster (`DiceGridView`), Sitz i = Zelle i, je Reihe ein Block mit Nummer (`block_marks`). Öffnen nur, wenn am Vorrat gerührt werden darf (`_fach_swap_live`); der erste Klick hat schon einen Block gewählt, `_undo_pool_tap` nimmt das zurück.
- **Gesten**: Tipp legt den Block auf die Prägebank, schließt und fährt an die Werkstatt; Zug tauscht zwei Würfel, nur innerhalb ihres Blocks (`_on_deck_glass_reordered`); Rechtsklick schließt. Ein Kamerawechsel schließt ebenfalls, ohne den Spieler zurückzureißen.
- EIN Weg hinaus (`_close_deck_glass`), EIN harter (`_settle_deck_glass_hard`). Das Zurren schließt HART, sonst fände das Versenken einen schon versenkten Vorrat.
- **Temporärer Rahmen** senkrecht von oben (`CameraRig.frame_rect_top`), ohne Moduswechsel: meldete er einen, bräche sich die Ansicht selbst ab. Die Lage davor merkt `_deck_glass_home`.
- **Eigener SubViewport** (`TableScreen.deck_glass_viewport`, nicht-HDR, `transparent_bg`): nur so gibt es echtes Per-Pixel-Alpha über dem Loch, und die Auflösung folgt der gemessenen Bildschirmdichte (`_deck_glass_resolution`). Der Zeiger geht VOR `_screen_forwards_pixel` dorthin (`push_deck_glass_input`).
- Der Schirm ist halb durchsichtig, DECKEND ist allein der Grund der Hinweis-Zeile (`foot_style`): Text braucht einen ruhigen Grund. Die Effekte der versenkten Würfel sind solange stumm (`_sync_pool_die_effects`), sonst zögen Seelen-Funken über die Kacheln.
- `pool_signature(defs)` ist die Frische-Frage des teuren Rasters: Instanz UND Inhalt, denn ein Umlegen ändert nur die Reihenfolge, ein `become` nur den Inhalt. Test `test/integration/test_deck_glass_view.gd`.

## Nebenwetten (`SideBetPanel`)
- **Das Fenster ist nichts als drei Knöpfe, und der Knopf IST der Stellplatz.** Sein Rechteck ist eine reine Funktion der Fenstergröße und in jedem Zustand dasselbe; Loch, Fassung und Körper messen daran (`counter_rects`, `counter_plot_radius`). `preferred_units()` sagt scene_root das Fenstermaß. Wett-Auskunft bleibt im Fenster und am Tresen, nie neben der Grube.
- Vor dem Setzen: die Bedingung so groß wie möglich, ihr Kern gold (`SideBet.goal_parts`), und das HANDELS-BAND mit dem Gewinn. Nach dem Setzen: EINE Melder-Zeile (`meter_line`, `meter_tint`). Den EINSATZ nennt das Preisfenster des Wett-Chips (`plot_state(i)`: Ton, Stand, `holds`, Einsatz; rot = unbezahlbar, „Lager voll“ sperrt Wetten mit Karten-Lohn).
- **EINE Quelle je Aussage**: `prize_label` ist die Gewinn-Formulierung (Knopf und Gruben-Schirm, ein Test hält sie einzig), `SideBet.live_state` die einzige Bedingungs-Auswertung, `counter_lies` die reine Regel, was wo liegt.
- **Lebenszyklus** (gemeldet über `set_lifecycle`): ab dem Setzen wartet JEDER Gewinn unten in der offenen Grube, auch der einer grün startenden Wette, denn oben sähe er aus wie gewonnen. Erfüllung hebt ihn (nur Bedingungen mit `decides_early`), Scheitern zieht ihn unten hinaus, die Abrechnung zeigt nur die Sieger. Über einer offenen Grube SCHWEIGT der Sitz (`plot_parked`), dort trägt der Schirm dieselbe Zeile; die gesenkte Platte zeigte sie sonst doppelt.
- **Setzen** geht von jeder Station, wo der Knopf zu sehen ist, bis zum Zurren der Runde. Das Angebot öffnet mit dem Laden; über eine offene Auslage nie neu würfeln (`_open_side_bet_betting`), die Einsätze wären weg. Stückelung und Lager-Plätze des Einsatzes werden VOR der Buchung gemerkt.
- Der Einsatz wird GEWORFEN (`_throw_bet_stake`): Geld steht im Halter, bis die Wette entschieden ist, Stempel und Energie schluckt der Tisch. Steuerwetten (`is_tax_bet`) zahlen beim Setzen nichts, ihre Rechnung tickt je Hand als Licht und läßt die Bedingung aufleuchten. Stempel-Einsätze verlangen Sorte und Größe aus dem Besitz (`GameRun.stake_packs_for`); wer nichts Passendes hat, sieht das Angebot nicht.
- **Körper sind nie Buchungsträger.** EIN Schreiber `_write_bet_counter`, Schlüssel = Plot und Rolle, nie der Ort; unveränderte Plots läßt er in Ruhe, und er räumt nur Abgangsware, die VOR ihm unterwegs war, sonst verschlänge ein zweiter Klick die Fahrt des ersten. Ist der Tresen verdeckt oder fährt die Kamera, wird der Auftritt GANZ aufgespart (`_bet_pending_rise`): ein hart geschriebener Endstand verschlänge die Ausgangslage der Fahrt.
- Harter Weg `_drop_bet_bodies`. Tests `test/integration/test_side_bet_panel.gd`, `test/integration/test_side_bet_counter.gd`, `test/unit/test_side_bet.gd`; Proben `tools/godot_bet_text_probe.gd`, `tools/godot_bet_chip_probe.gd`.

## Der Cover-Schirm der Jukebox (`JukeboxScreenView`)
- Malt die Cover in Spielreihenfolge in einer Reihe, waagerecht zu blättern, Nachbarn lugen gedämpft herein; ein Zug ordnet um, die Lampe schaltet einen Song aus. Er meldet Treffer in eigenen Pixeln (`hit` → Art, Song; Lampe vor Cover).
- Er gehört `JukeboxView` (table/), die ihn in einen SubViewport legt, der nur auf Anforderung zeichnet: `advance`, `set_drag` sagen mit `true`, daß neu gemalt werden muß. Reihenfolge und Abschaltungen führt der Musik-Direktor, gespeichert in `GameSettings`. Test `test/integration/test_jukebox_view.gd`.
