# Plan: Die AUSLAGE — ein Bauteil für Paket-Öffnung und BLOCK-ANSICHT (2026-12-06)

Spieler-Befund nach `docs/archive/plan_werkstatt_inspektor.md` (am selben Tag gebaut, nicht committet):

1. Würfel-Öffnung: die Die-View oben links (Lupe) soll weg; JEDE Option trägt ihre eigene
   Die-View in dieser Größe.
2. Das „+“ darf nur stehen, wenn die Upgrade-Fläche steht (erledigt: `DieViewDress`
   blendet den Koppler mit den Zonen-Körpern aus).
3. Die Öffnung hat die richtige Größe, liest aber wie ein großer Bildschirm — sie soll ein
   PHYSISCHES BAUTEIL sein.
4. Die Block-Auskunft (Matrix im Info-Schirm, sechs Mini-Netze) ist unverständlich. Statt
   dessen: ein KLICK auf die Reihe legt ihre sechs Würfel auf eine eigene Fläche, die die
   Werkstatt ersetzt — jede Die-View groß lesbar, dazu eine neue Zusammenfassung.

Die Antwort auf 1, 3 und 4 ist EIN Bauteil: die **AUSLAGE**. Sie fährt auf der Hebebühne der
Öffnungs-Zone (`zone_shaft`) aus dem Tisch und trägt bis zu sechs FÄCHER.

## 0. Was heute steht

- `PackChoiceView` (ui/) malt die Zone als Schirm (`backdrop`, `TableScreen.window_style()`),
  links die Lupen-Spalte (`lupe_rect`, `sync_lupe`, `lupe_hit_at`), rechts Kacheln; Kopf,
  Auskunft-Zeile und Knöpfe sind 2D.
- Zone (gemessen 1280 × 720): x 3615,6–4944,8, y 1994,8–2508,1 (1329,1 × 513,3 Display-px),
  beginnt an der Pool-Kante; VORSCHAU-Chip, Podest, Schalter fahren mit (`zone_bodies()`).
- Block: Hover über dem Seitenband zeigt `BlockCardView` im Info-Schirm und sechs Mini-Netze
  in der VORSCHAU (`hover_block`, `preview_mode() == "block"`, `set_block`), Tipp heftet an
  (`_toggle_block_pin`, `_block_tap_live`), Zug tauscht Blöcke.
- Vorbilder für „Fenster malt nichts, meldet Rechtecke; Körper aus `StationParts`“:
  `LuckStationView`/`LuckStationBody`, `SecretShopView`/`SecretShopBody`, `LaborView`/
  `LaborBody`. Chip mit Fenstern auf das Bild der Anzeige: `DieViewDress._chip(part, rect,
  holes)` (so ist die VORSCHAU gebaut).

## 1. Das Bauteil

**`AuslageView`-Rechnung in `PackChoiceView`** (ui/, bleibt das Fenster `opening_window`): es
malt KEINEN Schirm mehr (`backdrop` stirbt), nur noch, was durch Fenster zu sehen ist — die
Netze in den Chip-Fenstern und das Auskunft-Display —, und MELDET in Fenster-Pixeln:
`PARTS`/`part_rect`: `frame`, `plate_name`, `plate_count`, `plate_energy`, je Fach
`bay<i>` (`bay_rect(i, n)`), darin `seat<i>` (Sockel bzw. Mulde) und `chip<i>` samt
`chip_holes(i)` (sechs Zell-Fenster, bei Würfeln dazu das der Seele), `info` (Display),
`key0`/`key1` (Tasten; unsichtbare Knöpfe tragen den Klick wie am Schwarzmarkt).

**`AuslageBody`** (table/, code-gebaut aus `StationParts`, Stahl aus `ChipFrameView`):
- Rahmen in KLAVIERLACK (`MagazinTrayDress.lacquer()`) mit Stahl-Fase innen und
  Messing-Kante außen, dunkle Epoxid-Platte als Grund (kein halb durchsichtiger Schirm).
- Kopfleiste: zwei eingelassene Anzeige-Fenster (Name des Pakets bzw. „BLOCK n“; Zähler
  „WÄHLE k VON n“ bzw. „6 WÜRFEL“), bei Karten rechts die Energie — `Label3D` in der
  Disketten-Schrift wie an `LuckStationBody`.
- Je FACH: eine flache Stahl-Fassung; links der SITZ — für Würfel die KONTAKTLEISTE des
  Ladestreifens im Kleinen (Bett mit vier Eck-LEDs, Bild von `PoolFeederSled`), für Karten
  eine Lack-Mulde mit der Seite ihrer Sorte (`DrumFaceDress.build`, wie Magazin und Walze);
  rechts der DIE-VIEW-CHIP (dieselbe Bauart wie die VORSCHAU: Epoxid-Gehäuse, Beinchen,
  Fenster). Zwischen Sitz und Chip ein kurzer Bus-Zug mit Gold-Pads. Die Lichtkante des
  Fachs trägt den Zustand: Ruhe dunkel, Zeiger hell, GEWÄHLT Gold (`WorkshopView.GOLD`),
  bei Karten in der Sortenfarbe.
- Unten: das AUSKUNFT-DISPLAY als eingelassenes Fenster (Stahlrahmen) und rechts daneben
  die TASTEN als Körper (Kappe hebt sich unter dem Zeiger; primär gefüllt, sekundär
  dunkel; gesperrt gedimmt).
- `setup(parts)`, `seat(state, hard)` ist der EINE Schreiber (nur der Wechsel schreibt,
  `writes()`), `settle_hard()` der harte Weg. Emission unter der Bloom-Schwelle. Nichts ragt
  höher als ein liegender Würfel. Die Auslage ist Mitfahrer der Zonen-Hebebühne: sie steht
  nur, solange `_zone_picture_open`, und fährt mit der Platte herauf und hinab.

**Layout der Fächer** (rein, prüfbar): Reihen wie heute `per_row` (≤ 3 → eine Reihe; 4 = 2+2,
5 = 3+2, 6 = 3+3). Die Netz-Zelle ist die größte, die paßt, gedeckelt auf 1,3 × die Zelle der
Podest-Die-View (`podium_cell()`). Ziel, in Display-px: sechs Fächer ≥ 48, ein bis drei Fächer
≥ 65 (heutige VORSCHAU 64,9). Reicht die Höhe nicht, schrumpft die Zelle, nie Würfel oder
Karte („EINE Größe je Ding“).

## 2. Die drei Bilder der Auslage

**A · Würfel-Paket.** Je Option ein Fach: der Würfel im Sitz, sein Netz im Chip. Die Lupe
(`lupe_*`, `sync_lupe`, `lupe_hit_at`, `LUPE_UNITS`) STIRBT ganz. Das Auskunft-Display zeigt
`DieCardView` des überfahrenen Dings — Option ODER Vorrats-Würfel (angeheftet bleibt er) —,
eine überfahrene Netz-Zelle eines Chips tauscht sie gegen `FaceCardView`. Das Netz eines
Vorrats-Würfels zeigt die Öffnung NICHT mehr (Spieler-Entscheid: jede Option hat ihre eigene
Die-View; der Vorrats-Würfel spricht im Display). Zuordnen (Zug auf einen Pool-Würfel, Tipp)
und „Einsetzen (k)“/„Nichts nehmen“ bleiben, die Buchung bleibt.

**B · Karten-Paket.** Je Option ein Fach: die Karte in ECHTER Größe in der Mulde, ihr
Prägenetz groß im Chip (`PressNetView.stamp_net`). Kein Text je Seite. Das Display nennt
Name und Sorte der überfahrenen Option (die alte Auskunft-Zeile), eine überfahrene Chip-Zelle
ihren Zell-Hinweis. „Nehmen (k)“/„Nichts nehmen“ und „Neu mischen (1 ⚡)“ bleiben.

**C · BLOCK-ANSICHT** (neu). Ein TIPP auf das Seitenband einer Reihe (unter der Zug-Schwelle;
der Zug bleibt der Block-Tausch) öffnet die Auslage mit diesem Block:
- Die Zone verwandelt sich wie bei einer Öffnung (dieselbe Hebebühne, dieselben Mitfahrer;
  ein gewählter Podest-Würfel fliegt heim).
- Die Würfel der Reihe fliegen im TRAGE-BOGEN (Spieler-Zug) aus ihren Sitzen in die Fächer,
  Sitz i → Fach i; ihr Pool-Sitz bleibt leer, solange sie dort liegen (ein Würfel wird nie
  zweimal gezeigt). Ein Labor-Würfel läßt sein Fach leer mit „IM LABOR“.
- Jede Die-View zeigt ihren Würfel; das Display zeigt in Ruhe die ZUSAMMENFASSUNG, unter dem
  Zeiger die Würfel- bzw. Seiten-Auskunft des Fachs.
- **Zusammenfassung** (`BlockSummaryView`, ui/): je END-ZIFFER 0–9 eine Säule — oben die Zahl
  der Seiten, die Säule in ihrer Höhe, darunter die Ziffer, darunter „nW“ = auf wie vielen
  Würfeln sie vorkommt. Rechts: „Augen gesamt“, „Häufigste Ziffer: d auf n Würfeln“, und eine
  Zeile „Seelen n · Material n · Runen n“. Der Zeiger über einer Säule läßt in ALLEN sechs
  Die-Views die Seiten mit dieser End-Ziffer aufleuchten (und dimmt die übrigen). Die reine
  Rechnung bleibt in `BlockCardView` (statisch: `digit_total`, `dice_with`, `best_share`,
  `eye_total`), ihre Karten-Ansicht stirbt.
- Hinaus: Rechtsklick oder derselbe Reiter (die Würfel fliegen heim, die Zone fährt zurück);
  ein anderer Reiter wechselt den Block ohne Zonen-Fahrt (alte heim, neue herein). Der Reiter
  des gezeigten Blocks trägt Gold.
- MODAL wie die Öffnung (temporärer Kamera-Rahmen Pool ∪ Zone, kein Moduswechsel): Prägen,
  Walze, Magazin schweigen. Erlaubt, wo das Anheften erlaubt war (`_block_tap_live`): Pool-
  und Werkstatt-Station, alle Würfel der Reihe zu Hause; nie in Zwang, Raster, Öffnung,
  Labor-Wahl, Deal-Wahl, laufender Hand. Muß eine Öffnung oder ein Zwang beginnen, schließt
  die Block-Ansicht HART zuerst (`_close_block_view_hard`, auch Laufwechsel). EIN Zustand
  (`_block_view_row`), EIN Abgleich je Bild, Endzustand zuerst, Generations-Marke.
- In „Sichtbar heißt bedienbar“ als benannter Fall eintragen.

## 3. Was stirbt

`PackChoiceView.backdrop` und der gemalte Schirm, die Lupe samt Tests; `hover_block`,
`preview_mode() == "block"`, `preview_block_*`, `WorkshopInfoView.set_block`/`block_card`,
die Ansicht von `BlockCardView`, `_toggle_block_pin`/`_drop_block_pin`. Der Koppler steht
nur mit der Gleichung (schon gebaut).

## 4. Tests und Proben

- Je Skript einzeln per `-gselect`: Fach-Layout und Zell-Größen (`test_pack_choice_view`),
  `AuslageBody` (neues `test_auslage_body`: ein Schreiber, harter Weg, nichts ragt über die
  Würfelhöhe, keine zwei Teile teilen eine Fläche), `BlockSummaryView` samt Rechnung,
  Zonen-Körper ohne Block-Vorschau.
- EINE Sichtprobe `tools/godot_auslage_probe.gd` → `E:/Generated Images/Fumble/
  werkstatt_auslage_2026-12-06/`: Würfel-Paket mit 2 und mit 6 Optionen, Karten-Paket mit 3
  und 5, Block-Ansicht in Ruhe und mit überfahrener Säule, dazu eine Nahaufnahme eines Fachs.
  Gemessene Maße (Fach, Netz-Zelle in Display- und Bildschirm-px je Optionszahl) hier
  nachtragen.
- Am Ende EINMAL die volle Suite und ein Boot.

## 5. Doku

Root-`CLAUDE.md` (*Der INSPEKTOR und die LUPE* → Lupe und Block-Auskunft als Geschichte, neu
*Die AUSLAGE*; *Sichtbar heißt bedienbar*), `scripts/ui/CLAUDE.md`, `scripts/table/CLAUDE.md`.

## 6. Gemessen (2026-12-06, 1280 × 720, Probe `tools/godot_auslage_probe.gd`)

Zone 1329,1 × 513,3 Display-px (x 3615,6–4944,8), Würfelkante 72 Display-px, Podest-Zelle 68,3.

| Auslage | Bucht (Display-px) | Sitz | Chip | Netz-Zelle Display-px | Bildschirm-px |
|---|---|---|---|---|---|
| Würfel, 2 Optionen | 403,6 × 399,7 | 86,4 × 86,4 | 390,8 × 293,2 | 88,8 (= Deckel 1,3 × Podest-Zelle 68,3) | 53,6 |
| Würfel, 6 Optionen | 328,2 × 180,1 | 86,4 × 86,4 | 221,6 × 167,3 | 49,4 | 28,6 |
| Karten, 3 Optionen | 315,3 × 385,0 | 206,1 × 137,4 | 302,4 × 227,4 | 68,2 | 38,2 |
| Karten, 5 Optionen | 428,4 × 165,6 | 206,1 × 137,4 | 202,1 × 152,8 | 44,9 | 24,1 |
| Block (6) | 328,2 × 180,1 | 86,4 × 86,4 | 221,6 × 167,3 | 49,4 | 30,2 |

Display (Würfel, Block) 293,3 × 390,5, Karten-Streifen 973,5 × 45,8.

## 7. RUNDE 2 (Spieler-Befund am selben Tag, nach dem ersten Spielen)

Das Bauteil gefällt; vier Änderungen, für BLOCK-ANSICHT und PAKET-ÖFFNUNG gleich:

1. **Die Würfel sitzen VERSENKT.** In den rechten Fächern verdeckt der Würfelkörper Zellen
   seiner Die-View. Der Sitz eines Würfel-Fachs liegt darum unter der Auslage-Fläche (Ziel:
   die Oberseite des Würfels ragt höchstens ~ein Viertel Kante über die Netz-Ebene), so daß
   aus der Werkstatt-Sicht KEIN Würfel eine Zelle irgendeiner Die-View verdeckt (in der Probe
   je Fach nachmessen). Die Kontaktleiste wird zur Mulde mit Wänden. Karten bleiben, wie sie
   liegen. Wie das Loch entsteht, entscheidet die Umsetzung (Löcher in der Deckhaut der
   Zonen-Plattform nach dem Vorbild `sunk_floor_skin`/`display_skin_holes`, oder eigene
   Sitz-Löcher — frei sind die Plätze 3, 4, 9, 28–30, 33–35); „Endzustand zuerst“ und der
   EINE harte Weg gelten.
2. **Auch UPGRADES fährt in den Tisch, und dort steht die AUSKUNFT.** Solange die Auslage
   steht, sinken der UPGRADES-Chip am Walzen-Ende samt Energiezellen (`StorageBankView`),
   Füllstand, „+“-Feld und den Bus-Stücken dorthin unter den Tisch (eigene Hebebühne oder
   Erweiterung der Zone — die Zone ist dann ein L; nichts darf den Walzen-Graben schneiden),
   und an ihrer Stelle (UPGRADES ∪ „+“-Feld, gemessen etwa x 4247–4547, y 2491–2789) steigt
   das AUSKUNFT-DISPLAY der Auslage herauf, als eigener Körper im selben Stil (Rahmen,
   eingelassenes Fenster), verbunden mit der Auslage durch einen kurzen Bus. Es trägt, was
   heute die rechte Spalte trägt: Würfel-/Seiten-Auskunft unter dem Zeiger, bei Karten Name
   und Sorte, im Block in Ruhe die Zusammenfassung (Säulen groß, Zeilen lesbar). Die TASTEN
   bleiben an der Auslage (unterer Rahmen rechts) oder wandern unter das Display — was
   besser liest. Die Walze selbst und das Magazin bleiben stehen.
3. **Die Fächer nutzen die ganze Auslage.** Die rechte Display-Spalte entfällt, die Fächer
   teilen die volle Breite; die Die-Views werden so groß, wie das erlaubt. Die PAKET-ÖFFNUNG
   bekommt dieselbe Fach-Größe wie die Block-Ansicht bei gleicher Fachzahl (EINE
   Layout-Rechnung). Der Deckel 1,3 × Podest-Zelle fällt, wenn er jetzt begrenzt.
4. **Nichts wird beim Hinabfahren ABGESCHNITTEN.** Heute ragt der INFO-SCHIRM der Werkstatt
   links (Schachtwand-Abstand) und unten (Pool-Unterkante, die Zone endet darüber) über die
   Zone hinaus und wird während der Fahrt angeschnitten. Die Fläche, die in den Tisch fährt,
   wird so groß wie möglich (unten bis an die Fuge über den Walzen-Nummern, soweit Graben und
   Hohlräume es erlauben), und was dann vom Info-Schirm noch hinausragte, gibt der
   Info-Schirm im Normalzustand her: er wird so viel kleiner, daß er GANZ in der Zone liegt
   (`drum_layout`["info"]). Prüfen für beide Fahrten (hin und zurück) per Bildserie.
5. **Kamera.** Der Rahmen der Block-Ansicht (und der Öffnungen) zeigt keinen Tisch oberhalb
   der Werkstatt mehr als nötig: Rahmen = Pool ∪ Auslage ∪ Auskunft-Display (∪ Wurfplatz bzw.
   Trays, wo die Art es braucht), enger Saum.

Dazu aus der Sichtprobe: Tasten-Schrift lesbar machen („NICHTS NEHMEN“, „ZURÜCK“, die zweite
Taste bei Karten), und das Zeiger-Licht eines Fachs deutlich sichtbar.

### 7.1 Gemessen nach Runde 2 (2026-12-06, 1280 × 720, `tools/godot_auslage_probe.gd`)

| Was | vorher | jetzt |
| --- | --- | --- |
| Zone | 1329,1 × 513,3 | 1329,1 × 570,9 (bis 2565,7) |
| Info-Schirm der Werkstatt | 613,6 × 265,3 (x ab 3600,6, ragte hinaus) | 595,8 × 265,3 (x ab 3618,5, ganz in der Zone) |
| Schacht unter der Zone | – | 517,8 × 255,7 (x 4232,1, y 2565,7) |
| Auslage-Display | 293,3 × 390,5 (Spalte rechts) | 348,9 × 232,9 (im Schacht), Taste 151,8 × 81,6 |
| Würfel 2: Zelle | 88,8 = 53,6 Bildschirm-px | 122,1 = 72,5 |
| Würfel 6: Bucht / Zelle | 328,2 × 180,1 / 49,4 = 28,6 | 408,1 × 239,6 / 67,2 = 38,7 |
| Karten 3: Zelle | 68,2 = 38,2 | 93,5 = 54,0 |
| Karten 5: Zelle | 44,9 = 24,1 | 43,7 = 24,0 |
| Block (6): Zelle | 49,4 = 30,2 | 67,2 = 40,6 |
| Verdeckte Netz-Prüfpunkte im Block | – | 0 von 54 je Bucht |

## 8. RUNDE 3 (2026-12-06)

1. **Aufstellung nach der größten Zelle.** `PackChoiceView.bay_layout` sucht über alle
   Spaltenzahlen (ohne halbleere letzte Reihe) und beide Lagen — Sitz NEBEN oder ÜBER dem
   Chip — die größte Netz-Zelle; die Karte behält ihr Maß, was übrig bleibt, verteilt sich als
   gleiche Luft an Rand und zwischen den Buchten (kein totes Band zwischen den Reihen).
   `bay_grid()` meldet das gewählte Raster. Für mehr Zelle ist die Fassung knapper geworden:
   `FRAME_UNITS` 1,2 (vorher 1,6), Rand einer Bucht = Saumbreite `BAY_PAD_UNITS` 0,6 (zugleich
   die Fuge Sitz–Chip), Fuge zwischen Buchten `BAY_GAP_UNITS` 0,2, Chip-Rand 0,3. Im Körper liegt
   der Halter dafür `HALTER_LIFT` über der Grundplatte und die Beinchen eine Spur höher (keine
   geteilten Flächen). Block und Sechser-Würfel-Paket teilen dieselbe Bucht (Test).
2. **Die Ruhe-Tafel im Display.** Ohne Würfel unter dem Zeiger steht eine gesetzte Tafel
   (`_build_tafel`: Titel, Lichtstrich, Zeilen, gemeinsam eingepaßt): Würfel-Paket „Zieh eine
   Option auf einen Vorrats-Würfel.“, „k von K eingesetzt“, Paket-Zeile (`pack_line`: Name, Güte,
   Glück); Karten-Paket „Wähle deine Karten.“, „Noch n Wahlen“, „Ungewähltes verfällt.“,
   Paket-Zeile; vor dem Glückswürfel „Der Glückswürfel sagt, wie viele.“. Eine überfahrene Karte
   spricht als Tafel (Name · Größe, Wirkung), ihre Zelle mit dem Zell-Hinweis.
3. **Block-Zusammenfassung.** Die Ziffern-Spalten tragen 62 % der Höhe (Zahl, Balken, große
   Ziffer, „nW“), darunter zwei Kacheln AUGEN GESAMT (mit Ø) und HÄUFIGSTE ZIFFER (auf n W), dann
   eine Zeile Seelen/Material/Runen. Die überfahrene Ziffer bleibt golden in Spalte und Netzen.
4. **Der Bus-Stich.** Der Eingangs-Bus wird an der linken Kante des Display-Schachts geteilt:
   das Stück davor steht in `DieViewDress` unter `Festteile/EingangsBusFest` und fährt nie
   (`spec["lift"]`), nur der Rest fährt mit.
5. **Das Schild.** „6ER“ las in der Disketten-Schrift wie „GER“: das Schild nennt jetzt Sorte,
   Güte und die Zahl als eigene Ziffer (`plate_name`: „SEELEN-PAKET EDEL · 6 WÜRFEL“).
6. **Kopfraum.** Jeder enge Öffnungs- und Block-Rahmen wächst oben um `PACK_FRAME_HEAD_AIR`
   1,2 Welt: der höchste Punkt des Vorrats steht bei 39,6 statt 29,2 Bildschirm-px unter der
   Oberkante (Würfel-Paket); die Breite bindet, also bleibt der Maßstab gleich.

### 8.1 Gemessen nach Runde 3 (1280 × 720, `tools/godot_auslage_probe.gd`)

Zelle in Display-px = Bildschirm-px (Zone 1329,1 × 570,9, Display 348,9 × 232,9).

| Optionen | Karten: Raster, Lage | Karten-Zelle | Würfel: Raster | Würfel-Zelle |
| --- | --- | --- | --- | --- |
| 2 | 2 × 1, über | 104,3 = 57,5–60,2 | 2 × 1, neben | 125,7 = 74,6 |
| 3 | 3 × 1, über | 96,6 = 55,7 | 3 × 1, über | 96,6 = 55,5 |
| 4 | 2 × 2, neben | 71,4 = 39,2 | 2 × 2, neben | 71,4 = 41,0 |
| 5 | 5 × 1, über | 56,0 = 32,3 | 3 × 2, neben | 71,4 = 41,0 |
| 6 | 3 × 2, neben | 47,2 = 26,0 | 3 × 2, neben | 71,4 = 41,0 |

Block (6): 71,4 = 43,1. Ruhe-Tafel: Titel 28–31, Zeilen 19–22 Display-px (× 0,55–0,59 auf dem
Bildschirm). Fünf Karten erreichen 56,0 Display-px: mehr gibt die Zone nicht her — fünf
Netze nebeneinander brauchen je 4,3 Zellen, und zwischen ihnen stehen nur noch die zwei Säume.
