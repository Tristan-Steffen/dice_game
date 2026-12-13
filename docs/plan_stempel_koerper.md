# Plan: Stempel sind KÖRPER (Federstift-System)

Spieler-Entscheide 2026-12-13. Entwürfe: `tools/blender_stamp_system_draft.py`, `tools/blender_stamp_shop_draft.py`,
Bilder `E:/Generated Images/Fumble/stempel_system_entwurf_2026-12-13/`.

## 1. Was sich ändert

Eine Karte war ein Körper fester Größe (`DataCellView`, 5,18 × 3,46 Welt) mit aufgedruckter Form. Sie wird ein
STEMPEL: ein Glaskörper im Maß 1 : 1, Zelle = Brettzelle = Würfelkante (1,92 Welt), Dicke `T` 0,24.

- **Legen:** beliebig viele Stempel aufs Brett, solange sie passen; Stempel überlappen nie.
- **Größen:** KLEIN (bis 3 Zellen), MITTEL (bis 3 × 3), GROSS (bis 4 × 4). GROSS nur aus Royal-Paketen.
- **Brett:** die Würfelseiten liegen in einer WANNE so tief wie der Stempel dick ist; ein gelegter Stempel
  ruht auf der Seite und schließt bündig mit dem Rahmen.
- **Federstifte:** an jeder der 7 × 7 Kreuzungen ein Stift. In Ruhe ein flacher Goldpunkt; dockt ein Stempel,
  schießen die Stifte an den Ecken seiner Zellen hoch, greifen in die Eck-Kerben (0,15) und ihre Köpfe
  leuchten in der Sortenfarbe. Ton wie am Vorrat (`pool_latch`/`pool_release`).
- **Ergebnis:** die Würfelseite UNTER einem gelegten Stempel zeigt das Ergebnis (neue Zahl in Sortenfarbe,
  Material als Seitenfarbe, Rune als Zeichen). Der Stempel selbst trägt lose seine Wirkung groß im Glas,
  gelegt nur noch klein in der Ecke.
- **DOCK:** die Walze mit drei Scheiben stirbt. Rechts am Brett steht ein DOCK mit drei Plätzen (Stiftraster
  4 × 4 je Platz). Was dort steckt, wird ENTLADEN (alle Ladungen, Ladungen² zufällige Stempelungen,
  1 Energie je Karte). Der Ort entscheidet; der Schalter GENAU/ENTLADEN stirbt.
- **Ohne Form:** Erdungsklemme steckt als Ein-Zellen-Stück im Dock. Eine Seele dockt auf der Fassung über
  ihrer Würfelspalte. Die Blaupause ist gestorben.
- **Lager:** das Magazin (vier Umlauf-Trays) stirbt. An seiner Stelle steht das STEMPELLAGER: EIN Schlitten
  25 × 4 Zellen in derselben Wanne mit demselben Stiftraster, vier Sorten-Abschnitte, das Spiel packt selbst
  (nie Kante an Kante), der Schlitten rollt seitwärts unter Hauben, Leiste und Rollschiene darunter.
- **Pakete:** die Hülle behält ihren Grundriß; ein Sichtfenster zeigt die vorderste Form als Druck, drei
  Punkte die Optionen, die Schärpe die Güte. Die Öffnung im Hub hat drei Buchten als Wannen 4 × 4, in denen
  die Stempel 1 : 1 gefertigt werden.
- **Theke:** das Schubfach trägt ein Stiftraster 4 × 3; Einzel-Stempel dort höchstens MITTEL.

## 2. Wellen

1. **Regeln** (data/, core/, Tests): Formen und Klassen, Royal-Regel, Plan mit Sitzen `board`/`dock`/`soul`,
   Überlappungs-Verbot, Blaupause fort. Rückwärts-verträglich, die alte Bank läuft weiter.
2. **Körper und Prägebank:** `StampBody` (table/), `PinGridBody` (table/), Brett mit Wanne und Stiften,
   Dock, Seelen-Fassung; `PressBenchView` meldet Brett, Dock und gelegte Stempel; Walze, Bus-Matrix der
   Scheiben und Modus-Taste fallen. Die Karte fliegt weiter aus dem alten Magazin (Brücke bis Welle 3).
3. **Stempellager:** `StampStoreView` (ui/, Packung und Rects) und `StampStoreBody` (table/); Magazin-Klassen
   und ihre Löcher fallen.
4. **Pakete, Öffnung, Theke, Rest:** Sichtfenster der Hüllen, Buchten der Öffnung, Schubfach, Wett-Gewinn,
   Auszahlungs-Ablage; `DataCellView` und die Träger-Modelle fallen.

Jede Welle endet bootfähig und grün. Getestet wird je Welle einmal ganz am Ende.

## 3. Schnittstellen (wachsen mit den Wellen)

### Welle 1
Siehe den Bericht in Abschnitt 5 und `scripts/core/CLAUDE.md`.

### Welle 2
- `StampBody` (table/, `Node3D`): `setup(pack)`, `set_state(LOOSE|HELD|DOCKED)`, `set_turns(n)`,
  `cell_at(local)`, `arc_to(...)` (Trage-Bogen wie `DataCellView`), Maße `CELL` 1,92, `THICK` 0,24, `NOTCH` 0,15.
  EINE Größe überall.
- `PinGridBody` (table/): `setup(cols, rows, cell)`, `seat(corners: Dictionary /*Kreuzung → Farbe*/, hard)`
  ist der EINE Schreiber der Stifte, `settle_hard()`, Signal `latched(up)`.
- `PressBenchView`: `board_rect`, `dock_rect(i)`, `soul_rect(col)`, `laid()` → [{uid, seat, col, row, cell,
  turns, cells}], `ghost()`, `plan()`, `face_state(col, row)` → {value, material, rune, tint, result}.
- scene_root: EIN Abgleich `_sync_bench_stamps()` je Bild, EIN harter Weg `_bench_stamps_home_hard()`.

### Welle 3
- `StampStoreView.pack_layout(packs, cols, rows)` (rein): je uid {section, col, row, turns}; nie Kante an Kante,
  Abschnitt so breit wie sein Bestand, Mindestbreite 1 Spalte.
- `StampStoreBody.seat(state, hard)` der EINE Schreiber; Rollen wie die Magazin-Spalte (Zug, Rad, Schiene).

## 3a. Bestand, der am Karten-Körper hängt (Sichtung 2026-12-13)

- `DataCellView` (table/, 905 Zeilen): ~68 Stellen in `scene_root.gd` (14 907 Zeilen), dazu `CardPackView`
  (erbt von ihr, Treppe aus echten Karten), `ShelfStackView`, `BetCardStack`, `BetRewardBody`,
  `SecretShopBody.spawn_ware`, `ShopPlaceBody.ware_top`, `StampNetOven`, `CardRecessView`, `LiftShaftView`.
- Magazin: `PackDrawerView` (ui/, nur von `WorkshopView` instanziert; `CASSETTE_SCALE` an ~15 Stellen in
  scene_root), `ShelfStackView`, `PackPitView` (auch Chip-Tray und Theken-Gräben — bleibt), `MagazinTrayDress`
  (`lacquer()` nutzen fünf fremde Körper — bleibt bzw. zieht um), Löcher `PIT_MAGAZIN` 0,
  `PIT_MAGAZIN_TAIL0` 45–47, `PIT_DRUM` 20.
- Prägebank: `PressBenchView` (1 589 Zeilen; `_slices`, `lay_card`, `take_card`, `ghost`, `pin`, `plan`,
  `lane_state`, `bay_state`, `play_steps`), `PressBenchBody`, `DrumView`; `WorkshopView.drum_layout`,
  `slot_pack`, `deliver_pack`, `pack_anchor_px`, `arrival_anchor_px`.
- scene_root: `#region DAS PRÄGEN` 2603–2694, Datenzellen 2707–2940, die EINE Ankunft 2949–2990,
  Karten-Körper 6074–6470, Öffnung 6602–7260, aufgeklappte Würfel 7397–7760, Hinweis 9023.
- Öffnung: `PackChoiceView.bay_layout`, Options-Körper aus `scene_root._drop_pack_options`.
- Theke: `SecretShopView.BAY_INNER` 8,7 × 7,5; `ShopController.place_pad_size`.
- Sonst: Wett-Körper (`_spawn_bet_body`, `_throw_cell_body`), Auszahlung (`_raise_payout_batch`),
  Lieferungen (`_fly_pack_to_magazine`, `_fly_reward_cards`, `_fire_charm_pack`).
- Tests: `test_data_cell_view`, `test_pack_drawer_view`, `test_shelf_stack_view`, `test_press_bench_view`,
  `test_press_bench_body`, `test_pack_choice_view`, `test_card_pack_view`, `test_card_recess_view`,
  `test_bet_card_stack`, `test_drum_view`, `test_stamp_shape_view`, `test_workshop_drum_layout`.

## 4. Offen
- Balance der großen Formen (Augen je Zelle, Ladungen) ist vorläufig.
- Preise der Güten bleiben, bis ein Simulator-Lauf sie prüft.

## 5. Stand
- 2026-12-13: Welle 1 in Arbeit.
- 2026-12-13: Welle 2 steht: Stempel-Körper, Stift-Raster, Brett als Tray, EIN Dock rechts am Brett (4 × 8–12, das Spiel wählt die Lage), Hand/Andocken/Drehen/Heimflug, Walze und Adressmatrix-Bahnen entfernt. Offen: Magazin-Brücke (Welle 3), Pakete/Öffnung/Theke (Welle 4).
- 2026-12-13: Welle 3 steht: das STEMPELLAGER ersetzt das Magazin (ein Schlitten 25 × 4 Brettzellen, vier Sorten-Abschnitte, lose Stempel auf Stiften, Rollen in ganzen Spalten, Hauben, Lichtleiste und Rollschiene; Tipp hebt den Körper in die Hand, sein Platz bleibt frei, nach dem Prägen packt das Lager neu). Offen: Pakete/Öffnung/Theke/Wetten tragen weiter `DataCellView` (Welle 4).
- 2026-12-13: Welle 4 steht: jede Karte ist ihr Stempel-Körper (Paket-Sichtfenster, Öffnung als drei Tabletts mit Fertigung, Theke 4 × 3 bzw. 3 × 2, Wetten nebeneinander/gefächert, Flug ins Lager als EIN Körper); `DataCellView` und `StampNetOven` gelöscht, UI sagt überall „Stempel“. Offen: Auszahlungs-Ablage reist weiter als Licht ins Lager.
