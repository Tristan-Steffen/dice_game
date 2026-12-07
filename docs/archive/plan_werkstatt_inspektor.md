# Plan: INSPEKTOR mit drei Stufen, ÖFFNUNG ab der Pool-Kante mit LUPE (2026-12-06)

Spieler-Entscheid nach zwei Bildern aus dem Spiel (Würfel-Auskunft, Karten-Öffnung) und einem
Mockup mit vier Ansichten. Die Werkstatt beantwortet drei Fragen, und jede bekommt GENAU EINE
Fläche — nie stehen zwei halbe Flächen zugleich:

| Frage | Fläche | Auslöser |
|---|---|---|
| Was ist das? (nur lesen) | INSPEKTOR = VORSCHAU-Chip + INFO-SCHIRM | Zeiger auf einem Ding |
| Was passiert beim Prägen? | Walze → UPGRADES → „+“ → Podest | Karten stecken, Würfel gewählt |
| Was nehme ich? (modal) | ÖFFNUNGS-ZONE | Paket gekauft / gewonnen |

Der Inspektor behält seine Grammatik überall: **oben das Netz, darunter die Erklärung**, an
derselben Stelle rechts am Pool. Neu sind seine STUFEN Seite → Würfel → BLOCK.

## 0. Was heute steht (gelesen)

- `PackChoiceView.zone_rect(pool, anchor, clear, …)`: die Zone beginnt eine Fuge rechts der
  VORSCHAU (`anchor` = `preview`). Der linke Teil des INFO-SCHIRMS liegt darum NEBEN der Zone.
- `scene_root._sync_info_shown`: der Info-Schirm ist während `_zone_picture_open` unsichtbar —
  aber `_place_workshop_strip` meldet sein Rechteck weiter als ruhiges Deck-Feld
  (`set_deck_quiet_rects`, Teile `preview`, `info`, …). **Das ist der dunkle Umriß**, den der
  Spieler während der Öffnung sieht.
- VORSCHAU-Chip: Körper in `DieViewDress` (`Teile`), nicht in `zone_bodies()`; ihre Die-View
  in `WorkshopView` (`preview_net_rect`, `hover_die`, `preview_die`), während der Öffnung
  zeigt sie den überfahrenen/angehefteten Vorrats-Würfel (`net_hint_at`, `face_hit_at` unter
  `opening_shown`).
- Karten-Optionen liegen als echte Data-Cards in `CASSETTE_SCALE` auf der Auswahl; ihr Netz
  ist nur auf dem Körper zu lesen (Netz-Zelle ~35 Display-px), dazu EINE Textzeile unten.
- Würfel-Optionen sind Kacheln (Band + Netz, `tile_cell`), die Auskunft ist eine Textzeile.
- Block-Griff: `PoolFeederFrame.grip_row`/`row_at`, `scene_root._block_swap_live`, Zug bucht
  `GameRun.swap_blocks`. Eine Auskunft über einen Block gibt es nirgends.
- Eine überfahrene Magazin-/Walzen-Karte spricht im Info-Schirm nur als Text
  (`WorkshopInfoView.pack_info`).

## Welle 1 — Die ZONE beginnt an der POOL-KANTE, links darin die LUPE

**Regel:** „EINE Größe je Ding“ bleibt. Die Karten wachsen NICHT; lesbar macht sie die LUPE.

1. **Zone.** Sie beginnt eine Fuge (`DRUM_SHELF_GAP`, plus Kragen/Schachtwand wie heute
   `clear`) rechts vom POOL statt rechts der VORSCHAU; ihr rechtes Ende bleibt, wo es ist
   (Wurfplatz des Glückswürfels unverändert). Sie ist also um VORSCHAU + Fuge breiter und
   deckt VORSCHAU, den GANZEN Info-Schirm-Bereich bis zur Pool-Unterkante, PRÄGEN, Schale und
   Podest. `zone_rect` rein und prüfbar halten; `panel_width_for` = Lupen-Spalte + die
   bisherige Auswahl-Breite.
2. **Mitfahrer.** Der VORSCHAU-Chip fährt mit (in `DieViewDress.zone_bodies()` bzw.
   `_zone_riders`), die Vorschau-Die-View ist mit `opening_shown` fort und klick-taub
   (`hit_rects`, `_sync_equation_shown`). Der Info-Schirm ist wie heute fort.
3. **Der dunkle Umriß.** Solange `_zone_picture_open`, stehen `preview` und `info` (und was
   sonst unter der Zone liegt) NICHT in `set_deck_quiet_rects`; EIN Schreiber, mit dem
   Bild-Tausch der Zone (`_apply_zone_picture`) gesetzt, hart in `_seat_zone_hard`.
4. **Hohlräume.** `_zone_cavity_reach` / `_pool_cavity_reach` gegen die neue linke Kante
   prüfen: der Schacht der Zone darf den Pool-Schacht und den Walzen-Graben nicht schneiden.
5. **LUPE** (`PackChoiceView`): eine linke Spalte im Fenster (`lupe_rect()`,
   `lupe_net_rect()`, Breite in Einheiten, etwa die alte VORSCHAU-Breite), die Aufstellung
   (`_frame_rects`, `slot_rect`, `lineup_block`) nimmt den Rest. Ein feiner Steg trennt beide.
   - **Karten-Paket:** die Lupe zeigt NUR das Netz der Option — überfahren, sonst gewählt,
     sonst Option 0; sie wird nie leer. Gezeichnet als gewöhnliches Netz (dieselbe Quelle wie
     `PressNetView.stamp_net` / `DieNetView`), Zelle so groß wie die Spalte erlaubt (Ziel
     ≥ 1,8× die Zelle auf der Karte). **Kein Text je Seite, kein Titel** (Spieler-Entscheid:
     redundant) — Name und Sorte nennt weiter die eine Auskunft-Zeile unten.
   - **Würfel-Paket:** die Lupe zeigt, was heute die VORSCHAU zeigt — den überfahrenen bzw.
     angehefteten VORRATS-Würfel (das Ziel), sonst den Würfel der überfahrenen Option: oben
     sein Netz, darunter `DieCardView`, und eine überfahrene Netz-Zelle der Lupe tauscht sie
     gegen `FaceCardView` (die Regel des Info-Schirms). Anheften (`_toggle_pool_pin`) bleibt.
   - `WorkshopView.net_hint_at`/`face_hit_at` unter `opening_shown` ziehen in die Lupe um
     (`PackChoiceView.lupe_hit_at(pixel)`); in der Werkstatt bleibt davon nichts doppelt.
6. **Kamera.** `_dice_opening_frame_px` = Pool-Feld ∪ Zone ∪ Wurfplatz (der Info-Schirm liegt
   jetzt in der Zone), `_card_opening_frame_px` = Zone ∪ Trays. Der ZWANG ist unberührt.
7. Modul-Pakete (Wurfgrube) und der ZWANG (Raster) ändern sich nicht.

## Welle 2 — Die BLOCK-AUSKUNFT (dritte Stufe des Inspektors)

1. **Rechnung, rein** (`BlockCardView`, ui/, Bausteine von `FaceCardView` wie `DieCardView`):
   - `digit_matrix(dice)`: je END-ZIFFER 0–9 (wie `DieCardView.face_groups`) eine Zeile mit
     SECHS Feldern = die sechs Würfel in Sitz-Reihenfolge, Wert = wie viele Seiten dieses
     Würfels die Ziffer tragen; ein leerer Sitz (Labor) ist eine dunkle Spalte.
   - `digit_total(dice, d)`, `dice_with(dice, d)`, `best_share(dice)` („6 / 6 Würfel mit 4“ —
     die Ziffer, die die meisten Würfel tragen), Summe und Schnitt der Augen.
2. **Ansicht.** Dieselbe Grammatik wie die Würfel-Auskunft: dort sechs Felder = sechs Seiten,
   hier sechs Felder = sechs Würfel. Links die sechs SEELEN als Element-Kacheln (ohne Seele
   dunkel), in der Mitte die Matrix (nur Ziffern, die vorkommen; Feld leuchtet, heller mit
   der Zahl, darin die Zahl; rechts je Zeile die Summe), rechts „Augen gesamt“, „Ø je Seite“
   und `best_share`. `WorkshopInfoView.set_block(dice, row)` → `block_card()`; Titel, Wirkung
   und Geste schweigen wie beim Würfel.
3. **VORSCHAU.** Zeigt beim Block die sechs Netze klein, 3 × 2 (`preview_block_rects()`).
   Ist der Block ANGEHEFTET, darf der Zeiger dorthin: ein überfahrenes Mini-Netz zeigt
   diesen Würfel in der Würfel-Stufe (Info-Schirm), verläßt der Zeiger es, steht wieder der
   Block.
4. **Auslöser** (`scene_root`): der Zeiger über dem SEITENBAND einer Reihe
   (`PoolFeederFrame.grip_row`) ohne Zug zeigt ihren Block; ein TIPP unter der Zug-Schwelle
   heftet ihn an bzw. löst ihn (`_toggle_block_pin`, hart `_drop_block_pin`), ein Zug bleibt
   der Block-Tausch. Rechtsklick löst zuerst die Heftung. Vorrang: Seite > Würfel > Block
   unter dem Zeiger > angehefteter Block. Der Reiter des gezeigten Blocks trägt Gold
   (über den EINEN Abgleich `_sync_pool_feeder`). Hover antwortet überall, wo der Vorrat
   steht; der Tipp nur an Pool- und Werkstatt-Station. Nichts davon während einer Öffnung,
   im Raster, im Zwang; der Laufwechsel räumt hart. Reihen hinter dem letzten Block schweigen.

## Welle 3 — Eine KARTE spricht in der VORSCHAU

Eine überfahrene Magazin- oder Walzen-Karte zeigt ihr Prägenetz in der VORSCHAU-Die-View
(dieselbe Netz-Quelle wie die Lupe), der Info-Schirm behält `pack_info`. Eine überfahrene
Zelle erklärt sich wie heute (`cell_info`). Die VORSCHAU ist damit die Lupe für alles, was
ein Netz hat: Würfel, Block, Karte.

## Was stirbt

`zone_rect`s Anker an der VORSCHAU; die Vorschau als Auskunft der Würfel-Öffnung
(`net_hint_at`/`face_hit_at` unter `opening_shown`); der Info-Schirm in den Öffnungs-Rahmen.

## Tests und Proben

- Unit/Integration, je Welle NUR das eine Skript per `-gselect`: Zone und Lupe
  (`test_pack_choice_view`), Ruhe-Felder während der Öffnung, `BlockCardView`-Rechnung
  (leerer Sitz, Mehrstellige wie 12 → Ziffer 2, `best_share`), `WorkshopInfoView.set_block`,
  Vorschau-Block-Rechtecke.
- EINE Sichtprobe `tools/godot_inspector_probe.gd` → `E:/Generated Images/Fumble/
  werkstatt_inspektor_2026-12-06/`: Karten-Öffnung, Würfel-Öffnung mit überfahrenem
  Pool-Würfel, Block-Auskunft (frei und angeheftet), Karte in der Vorschau. Gemessene Maße
  (Zone, Lupen-Zelle in Display- und Bildschirm-px) in diesen Plan und in die CLAUDE.md.
- Am Ende EINMAL die volle Suite und ein Boot (`scene_root.gd` ist angefaßt).

## Doku

Kurz in `CLAUDE.md` (Punkt *Die WERKSTATT in LAYOUT E* / *Die PAKET-AUSWAHL*: Zone ab Pool,
Lupe, Block-Auskunft; „Sichtbar heißt bedienbar“: der Block-Tipp), `scripts/ui/CLAUDE.md`,
`scripts/table/CLAUDE.md`. Alte Sätze, die die Zone rechts der Vorschau beschreiben, als
Geschichte markieren statt neue Absätze daneben zu stellen.

## Umgesetzt und gemessen (2026-12-06)

Gemessen 1280 × 720 mit `tools/godot_inspector_probe.gd`, Bilder
`E:/Generated Images/Fumble/werkstatt_inspektor_2026-12-06/`:

- Pool x 2916,4–3577,9, y 1994,8–2546,0. ZONE x 3615,6–4944,8, y 1994,8–2508,1
  (1329,1 × 513,3 Display-px; links bleibt die Schachtwand `clear` 15 px frei, unten endet sie
  an `zone_bottom`).
- LUPE 320,8 × 495,0 ab x 3624,8. Karten-Paket: Netz 306,1 × 227,8, Zelle **71,2 Display-px =
  34,3 Bildschirm-px** (auf der Karte ~35 Display-px, also 2,0×). Würfel-Paket: Netz
  271,1 × 201,7, Zelle **63,0 Display-px = 33,0 Bildschirm-px**, Auskunft darunter 306,1 × 271,2.
- Kamera: Würfel-Paket x 2808,4–5071,2, y 1994,8–2546,0; Karten-Paket x 2916,4–5071,2,
  y 1994,8–3161,3.
- BLOCK-KARTE im Info-Schirm 586,3 × 249,4 Display-px; die kleinen Netze der VORSCHAU haben
  Zelle 21,6 Display-px = 10,5 Bildschirm-px.

Abweichungen: der linke Streifen des Info-Schirms (die 15 px Schachtwand) liegt nicht unter der
Zone — er ist während der Öffnung unsichtbar und sein ruhiges Feld ist gestrichen. Die VORSCHAU
ist während einer Öffnung ganz fort (in `EQUATION_NODES`), ihr Chip fährt mit
(`DieViewDress` Knoten `Vorschauteile`, `seat_preview(rect, holes)`, die Fenster je Modus aus
`WorkshopView.preview_holes_px()`).
