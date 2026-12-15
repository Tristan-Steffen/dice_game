# Plan: Die STATIONEN der Werkstatt

Stand 2026-12-14. Spieler-Entscheide aus dem Gespräch dieses Tages. **Umgesetzt: alle neun Stationen (Wellen 1–6), siehe Abschnitt 11.**

## 1. Idee

Rechts unten in der Werkstatt steht eine BUCHT, die ihr Gerät wechselt: die STATION. Eine Station
verbessert, verändert oder verwertet die Stempel (und in einem Fall die Seelen), die der Spieler
gesammelt hat. Es steht immer höchstens EINE Station; welche, entscheidet der Spieler in Runde 4
jedes Akts über die Leiterbahn. Bis zur ersten Wahl ist die Bucht mit einem GITTER verschlossen.

Ziele:
- Stempel bekommen eine eigene Entwicklung (heute: kaufen, prägen, ausbrennen).
- Der Akt bekommt eine Mitte: Runde 4 ist eine andere Entscheidung als die Runden 1–3.
- Der Tisch hat einen Ort, der sich sichtbar verändert.

Gegenbeispiel im eigenen Haus: das LABOR (gestorben 2026-12-08, „praktisch nie benutzt“,
`docs/labor_funktionen.md`). Was die Station anders macht: sie steht in der Blickachse der
Werkstatt, sie ist knapp (eine von neun, für rund sechs Runden), und das Lager (24 Plätze) macht
Druck. Jede Station hat darum genau EINE Handlung.

## 2. Layout: A · Kompakt-Raster

Spieler-Wahl aus `E:/Generated Images/Fumble/werkstatt_anordnung_mock_2026-12-14/`, mit einer
Änderung: der Info-Schirm bleibt oben rechts neben den Tasten, die leere Ecke darunter wird die
Bucht der Station.

```
Vorrat  | Brett  | Tasten | Info
Matrix  | Lager  | STATION (unter Tasten und Info)
```

**Seit dem 2026-12-15 HOCHKANT** (Spieler-Wunsch, was hier über Lage und Breite steht, ist
Geschichte): der Info-Schirm steht unter PRÄGEN/ENDZIFFER, die Bucht darunter bis zur
Lager-Unterkante, beide gleich breit; siehe Abschnitt 11.

- Die Bucht steht rechts neben dem Lager, oben bündig mit ihm und so hoch wie es, links ab der
  linken Tasten-Kante, rechts bis zur rechten Kante des Info-Schirms.
- Die Kamera der Werkstatt rahmt danach ein Rechteck ohne leere Ecke.
- Zu messen bei der Umsetzung: Maße der Bucht in Display-px, Zellgröße am Brett in Bildschirm-px
  vorher und nachher.

## 3. Die Bucht und ihr Gitter

- Körper `StationBayBody` (table/): Lackrahmen wie die Theke, darin ein ROLLGITTER (dieselbe
  Sprache wie die Rolltore des Ladens, `ShopPlaceBody`), dahinter dunkel.
- Zustände: ZU (keine Station, Schild „AB RUNDE 4“), OFFEN (Station steht), WECHSEL (Gitter fährt
  zu, drinnen getauscht, Gitter fährt auf — derselbe Ablauf wie das Neu-Mischen eines
  Schubfachs).
- `seat(state, hard)` ist der EINE Schreiber, Endzustand zuerst, `settle_hard` der harte Weg
  (Laufwechsel).
- Fenster `StationView` (ui/) malt nichts: es meldet Teile, Schlitze und Tasten in Display-px und
  je Station reine Daten; die Körper gehören scene_root.
- Die Station wird nur an der WERKSTATT-Station der Kamera bedient (dieselbe Ausnahme wie die
  Prägebank); der Info-Schirm antwortet überall.

## 4. Die Wahl auf der Leiterbahn

- Reihen 1–3 der Karte bleiben, wie sie sind (verzweigt).
- **Reihe 4 ist die STATIONS-REIHE**: ihre drei Knoten tragen je eine Station und den Malus ihrer
  Bahn, KEINE Schaltung — die Station ist der Bonus (Spieler-Entscheid).
- Die Verzweigung bis Reihe 4 bleibt zufällig: vom Start der Karte aus ist jede Station
  erreichbar, aber wer links beginnt, erreicht die rechte womöglich nicht mehr (Spieler-Entscheid).
  Die Wahl der Station beginnt also in Runde 1; die Karte zeigt die Stationen von Anfang an.
- **Nach Reihe 4 verzweigt nichts mehr**: Reihe 4 → Reihe 5 führt nur geradeaus. Wer in Runde 4
  eine Station nimmt, nimmt den Knoten der Runde 5 derselben Bahn mit. Die Karte zeigt beide
  zusammen.
- Die AKTUELLE Station liegt immer auf einem der drei Knoten (Behalten heißt: diesen Knoten
  nehmen). Die anderen zwei werden ohne Zurücklegen aus den übrigen gezogen. Welche Station auf
  welcher Bahn liegt, wird je Akt gewürfelt — sonst hinge die rechte Bahn (Knebel) immer an
  derselben.
- Die Station wechselt mit der Unterschrift in Runde 4 und steht bis zur Unterschrift der Runde 4
  des nächsten Akts — also über die Boss-Runde hinweg, rund sechs Runden.
- Im ersten Akt ist die Bucht in den Runden 1–3 zu.
- `GameRun`: `station` (Id, leer = keine), `station_offers` (drei Ids je Akt, gewürfelt mit der
  Karte), `take_path` setzt in Reihe 4 die Station, Signal `station_changed`.

## 5. Gemeinsame Regeln aller Stationen

- **EINE Benutzung je Runde** (`station_used_this_round`, zurück am Rundenbeginn wie die
  Prägung). Ausnahme: der Entlader, siehe dort.
- Benutzt wird im selben Fenster wie das Prägen (vor der Unterschrift bzw. im Laden).
- Stempel kommen per Tipp aus dem Lager in die Schlitze der Station, solange die Station den
  Zeiger hat (offene Frage 3: wie wählt der Tipp zwischen Leser und Station).
- Gebucht wird in `GameRun` (`station_*`-Methoden, ungültig = nichts gebucht), dann spielt der
  Körper. Ergebnisse landen im Lager über die EINE Ankunft.
- Das Lager bleibt bei 24: eine Station, die Stempel erzeugt, verweigert bei vollem Lager.
- Jede Station spricht im Info-Schirm: was hinein muß, was herauskommt, was es kostet.

## 6. Die neun Stationen

Kosten und Zahlen sind VORSCHLÄGE für den ersten Wurf.

| Nr. | Station | Handlung | Kosten |
|---|---|---|---|
| 1 | **Verschmelzer** | Drei Stempel derselben Sorte werden einer. | frei |
| 2 | **Ladestation** | +1 Ladung auf einen Stempel, höchstens 3. | 2 Energie |
| 3 | **Umpräger** | Die Wirkung eines Stempels geht auf die Form eines anderen. | Zellen² Geld |
| 4 | **Entlader** | Entlädt Stempel zufällig im Block. | 1 Energie je Stempel |
| 5 | **Formfräse** | Eine Zelle an die Form setzen oder eine abnehmen. | Geld nach Zellzahl |
| 6 | **Kopierer** | Verdoppelt einen Stempel; die Kopie hat 1 Ladung. | Geld nach Klasse |
| 7 | **Wandler** | Würfelt die Wirkung in ihrer Sorte neu, Wahl aus drei. | 1 Energie |
| 8 | **Schredder** | Zerstört einen Stempel für Energie. | frei |
| 9 | **Seelenschmiede** | Würfelt die Seele eines Würfels neu, gleiche Seltenheit, Wahl aus drei. | offen |

### 6.1 Verschmelzer
- Drei Stempel DERSELBEN Sorte (Zahl, Material, Rune). Sonder- und Seelen-Stempel nie.
- Ergebnis: EIN Stempel der nächsten Klasse (klein → mittel → groß; drei große bleiben groß).
  Form neu gewürfelt aus der Klasse.
- Zahl: Budget = Summe der drei Budgets. Material/Rune: die Wirkung des ERSTEN eingelegten.
- Ladungen: die höchste der drei.
- Nebenwirkung: macht zwei Lagerplätze frei.

### 6.2 Ladestation
- +1 Ladung, Deckel 3 (`charges_max` wächst mit). Sonder-Stempel nie (Spieler-Entscheid).
- Achtung Entlader: er feuert Ladungen² Schüsse, +1 Ladung ist dort weit mehr wert als beim
  genauen Prägen. Darum Energie als Preis.

### 6.3 Umpräger
- Zwei Stempel: SPENDER (Wirkung) und FORM. Der Spender wird verbraucht, die Form behält ihre
  Ladungen.
- Preis: (Zellen der Form)² Geld — 1 bis 25 (4 × 4-Klasse bis 256, siehe Frage 6).
- Nur Material und Rune als Spender ohne weiteres. Sonder-Wirkungen (Pfeil, ×n, Operatoren,
  Veredelung) bleiben einzellig: als Spender gesperrt.
- Zahl als Spender: der Wert wird neu gerechnet (Budget des Spenders / Zellen der Form,
  mindestens 1) — die Regel „groß ist breit, aber flach“ bleibt.

### 6.4 Entlader
- Das ENTLADEN zieht aus der Prägebank hierher: die Taste ENTLADEN (Runde 4 vom 2026-12-14),
  `set_discharge`, der violette Modus der Leser und `PRESS_SEAT_DOCK` an der Bank fallen.
- Die Station hat eigene Schlitze (Vorschlag 3). Gesteckte Stempel entladen beim PRÄGEN mit, auf
  den Block der Bank, zu den heutigen Regeln (alle Ladungen, Ladungen² Schüsse, 1 Energie je
  Stempel). Sie zählen NICHT gegen die vier Leser — das ist der Lohn der Station.
- Die Einmal-je-Runde-Regel ist hier die Prägung selbst.
- Folgen: ohne Entlader gibt es kein Entladen (auch nicht in den ersten drei Runden eines
  Laufs). Schaltungen, die am Entladen drehen (`discharge_shots`, `discharge_cost`), liegen nur
  auf der Karte, solange der Entlader steht oder in Reihe 4 ausliegt. Die Erdungsklemme
  (Sonder-Stempel: gesteckt verbraucht die Prägung die eine Prägung der Runde nicht) steckt weiter
  in einem Leser der Bank; sie braucht das Dock nicht.

### 6.5 Formfräse
- ANSETZEN: eine Zelle an eine freie Kante, die Form bleibt über Kanten verbunden und in ihrer
  Klassen-Grenze (höchstens 4 × 4). Der Spieler wählt die Stelle.
- ABNEHMEN: eine Zelle, die Form bleibt verbunden; nie die letzte Zelle.
- Zahl: das Budget bleibt, der Wert je Zelle wird neu gerechnet (abnehmen bündelt, ansetzen
  verdünnt). Material/Rune: die neue Zelle trägt dieselbe Wirkung.
- Sonder-Stempel bleiben einzellig: gesperrt.
- Preis: ansetzen (neue Zellzahl)² Geld, abnehmen frei.

### 6.6 Kopierer
- Ein Stempel hinein, zwei heraus: das Original unverändert, die Kopie mit 1 Ladung.
- Sonder-Stempel sind erlaubt (Spieler-Entscheid), Seelen-Stempel nicht.
- Preis: klein 6, mittel 12, groß 20 Geld. Braucht einen freien Lagerplatz.

### 6.7 Wandler
- Ein Stempel hinein, drei neue Wirkungen DERSELBEN Sorte zur Wahl (Zahl: drei Werte um das alte
  Budget; Material: drei andere Materialien; Rune: die übrigen Runen — bei drei Runen sind das
  nur zwei, siehe Frage 8). Form und Ladungen bleiben.
- „Behalten“ ist keine der drei Optionen; die Energie ist dann trotzdem weg.
- Die Wahl zeigt die Öffnungs-Seite im Hub nicht — sie steht in der Bucht selbst (drei Schirme).

### 6.8 Schredder
- Ein Stempel hinein, Energie heraus: Zellen × Ladungen / 3, aufgerundet, mindestens 1, höchstens
  bis zum Energie-Deckel.
- Die schwächste Station für sich; sie lebt vom vollen Lager und vom Energie-Hunger anderer
  Systeme. Beobachten.

### 6.9 Seelenschmiede
- Die einzige Station, die an einem WÜRFEL arbeitet: ein Würfel der Bank mit Seele wird gewählt,
  drei Seelen DERSELBEN Seltenheit liegen zur Wahl (ohne die alte, ohne einzigartige, die schon
  im Vorrat sind), eine ersetzt die alte.
- Ein Würfel ohne Seele ist kein Ziel.
- Kosten: offen (Frage 9). Vorschlag: Energie nach Seltenheit 1/2/3/4.
- Vorschau wie bei der Seelen-Karte: `WorkshopInfoView.set_compare`.

## 7. Betroffener Bestand

- `GameRun`: Station, Angebote, Benutzung je Runde, neun `station_*`-Buchungen; `roll_path_map`
  (Reihe 4 → 5 nur geradeaus, Stations-Angebote), `take_path`; Entladen aus `press_cards` heraus
  in den Entlader.
- `BossStamp`/`Pack`: Form ändern (ansetzen/abnehmen, Verbundenheit prüfen), Klasse wechseln,
  Wert neu rechnen, kopieren.
- `PathMapView`: Reihe 4 zeigt die Station am Knoten, Reihen 4–5 als ein Strang.
- `WorkshopView.drum_layout`/`PressBenchView.layout`: Layout A, die Bucht.
- `PressBenchView`/`PressBenchBody`: Taste ENTLADEN und Entlade-Modus fallen.
- Neu: `StationView` (ui/), `StationBayBody` (table/), je Station ein Einsatz.
- `Circuit`: Entlade-Schaltungen an den Entlader gebunden.
- Lexikon: Kategorie „Stationen“.

## 8. Wellen

1. **Layout A und die verschlossene Bucht**: Werkstatt umstellen, Bucht mit Gitter und Schild,
   noch ohne Funktion. Sichtprobe, Maße.
2. **Die Wahl**: Leiterbahn Reihe 4/5, Stations-Angebote, `station` in GameRun, Gitter öffnet
   und wechselt; ein Platzhalter-Einsatz.
3. **Die ersten vier Stationen**: Ladestation, Schredder, Kopierer, Wandler (je eine Handlung auf
   EINEM Stempel, kein Formen-Umbau).
4. **Formen**: Verschmelzer, Umpräger, Formfräse.
5. **Entlader und Seelenschmiede**: der Umzug des Entladens samt Schaltungen; die Seelen-Wahl.
6. **Eichung**: Preise, Simulator, Lexikon.

Jede Welle: Tests je Skript mit `-gselect`, EIN Suiten-Lauf am Ende, Boot nach Änderungen an
`scene_root.gd`, Sichtprobe nach `E:/Generated Images/Fumble/stationen_<welle>/`.

## 9. Das Gehäuse der Station (Grundentwurf)

Skizze: `E:/Generated Images/Fumble/station_entwurf_2026-12-14/station_grundentwurf.png`.
Alle Stationen teilen EIN Gehäuse, gelesen von links nach rechts:

- **Namensschild und Lichtkante** in der Farbe der Station.
- **EINLAGE**: 1–3 Schlitze in Riegel-Größe (wie im Lager); eine Station zeigt nur so viele, wie
  sie braucht (Verschmelzer 3, Umpräger 2, sonst 1; die Seelenschmiede keinen — ihr Ziel ist ein
  Würfel der Bank).
- **SCHIRM**: vorher → nachher, Kosten, Verweigerung samt Grund; beim Wandler und der
  Seelenschmiede die drei Optionen zur Wahl.
- **EINE Taste** löst aus (Wort der Station, Preis darunter); die Lampe ist grün = bereit, aus =
  diese Runde benutzt.
- **AUSGABE**: dort fährt das Ergebnis heraus und fliegt ins Lager.
- ZU: Rollgitter über der ganzen Bucht, Schild „AB RUNDE 4“.

**Einlegen**: solange ein Schlitz der Station frei ist, steckt ein Tipp im Lager wie heute in den
nächsten freien LESER; ein Tipp auf einen freien Schlitz der Station macht sie zum Ziel (ihr Rand
leuchtet), dann steckt der nächste Tipp im Lager dorthin. Ein Rechtsklick auf einen Schlitz wirft
aus.

## 10. Annahmen zu den offenen Fragen (bis der Spieler anders entscheidet)

1. „Einmal je Runde“ gilt für ALLE Stationen (Entlader: die Prägung selbst).
2. Umpräger-Preis: Zellen², gedeckelt auf 64 Geld.
3. Wandler bei Runen: Wahl aus den zwei übrigen Runen.
4. Seelenschmiede: Energie nach Seltenheit 1/2/3/4.
5. Die aktuelle Station liegt immer auf einem Knoten der Reihe 4; sie darf unerreichbar sein.

## 11. Stand

(Jede Welle trägt hier ein: was steht, was gemessen wurde, was offen blieb.)

### Welle 1 und 2 (2026-12-14)
Steht:
- Layout A: `WorkshopView.drum_layout` meldet `station` (`station_rect_for`: oben bündig und so hoch
  wie das Lager, links ab der Tasten-Kante, aber nie näher als `STATION_GAP` 2 u am Lager — das Lager
  reicht gemessen 1 px über die Tasten-Kante —, rechts bis zur Info-Kante); `bounds`, `hit_rects`,
  `bench_rect`, Kamera-Rahmen und ruhige Deck-Felder tragen die Bucht.
- `Station` (data/): neun Stationen mit id, Name, Kürzel, Farbe, Schlitzen, Tastenwort, Text, Kosten.
- `StationView` (ui/, Kind der WorkshopView, malt nichts): `layout(bay, cell, count)` → plate,
  slots, screen, key, lamp, output, sign; `set_station`, `put`/`eject`/`slots`/`uids`/`slot_of`,
  `arm`/`armed_slot`/`is_tap_target`, `hit_at`, `click`/`right_click`, `set_locked`, `body_state()`;
  Signale `slot_armed`, `slots_changed`, `slot_ejected`, `key_pressed` (Taste aus: `key_enabled`).
  Ein Lager-Tipp steckt in den Ziel-Schlitz (`WorkshopView.slot_pack`), ein Stempel in der Station
  fehlt im Lager (`absent_uids`).
- `StationBayBody` (table/): Lackrahmen mit Stahl-Fase und Messing, Gitterkasten hinten, ROLLGITTER
  (Querstäbe + Längsstäbe), Schild „AB RUNDE 4“; Einsatz je Station (Namensschild, Lichtkante,
  Schlitz-Betten, Schirm mit Text, Taste mit Wort und Kosten, Lampe „bereit · 1× je Runde“, Ausgabe).
  `seat(state, hard)` ist der EINE Schreiber (ZU/OFFEN/WECHSEL), `settle_hard()` der harte Weg,
  `slot_pose(k)` die Lage eines quer liegenden Riegels.
- GameRun: `station`, `station_offers`, `station_used_this_round` (Rundenbeginn setzt zurück),
  `station_changed`, `set_station`, `station_view`, `station_ready`, `STATION_ROW` 3. Reihe 4 trägt
  Station + Malus, keine Schaltung, führt nur geradeaus; die stehende Station liegt immer aus, die
  Bahnen werden je Akt gemischt; `take_path` in Reihe 4 setzt die Station.
- PathMapView: Reihe-4-Knoten nennen die Station (Name in ihrer Farbe, Kürzel statt Zeichen), Reihe
  4–5 liegen als EIN Strang in der Stationsfarbe; die Auskunft nennt Station, Text, Kosten.
- scene_root: `_place_station_bay`, `_sync_station_bay` (je Bild), `_sync_station_sticks`,
  `_plug_station_stick`, `_release_station_stick`, `_station_right_click`, `_station_hard`
  (Laufwechsel über `_drop_data_cells`).

Gemessen (1280 × 720): Bucht x 4175,5–5074,0, y 2742,1–3038,3 (898,5 × 296,3 Display-px). Brettzelle
an der Werkstatt-Weitsicht 52,1 Bildschirm-px, mit und ohne Bucht im Rahmen gleich (die Bucht liegt
im bisherigen Rahmen). Bilder `E:/Generated Images/Fumble/stationen_welle1/`, `stationen_welle2/`,
Probe `tools/godot_station_probe.gd`.

Offen: die Handlungen (Welle 3 ff.), die Taste bleibt dunkel; die Schlitze tragen noch keine
Beschriftung „EINLAGE“/„AUSGABE“; ein Stempel in der Station ist im Rest des Spiels (Prägen,
Verbrauch) noch nicht besonders behandelt — ausgebrannte fallen über `forget` heraus.

### Welle 3 und 4 (2026-12-14)

Die sieben Handlungen ohne Würfel-Ziel sind spielbar: Ladestation, Schredder, Kopierer, Wandler,
Verschmelzer, Umpräger, Formfräse.

- GameRun: `station_preview(uids, arg)` (rein; {ok, error, money, energy, gain, consumes, result,
  new_shape, options}) und `station_book(uids, arg, rng)` (atomar, ungültig = {}); Konstanten
  `STATION_CHARGE_ENERGY` 2, `STATION_CHARGE_CAP` 3, `STATION_CONVERT_ENERGY` 1,
  `STATION_COPY_PRICES` 6/12/20, `STATION_PRICE_CAP` 64; `shred_energy`, `station_square_price`;
  Wandler-Zustand `station_options`/`station_option_uid`, geleert zu Rundenbeginn und in
  `set_station` (`clear_station_options`). Fehler-Schlüssel: none, empty, sort, max, store, pick,
  mixed, donor, form, cell, used, money, energy.
- BossStamp (data/): eigene Formen (`CUSTOM`, `shape_name`, `klass`, `of_offsets`, `normalized`,
  `connected`, `add_spots`/`remove_spots` mit `MAX_SIDE` 4, `value`, `budget`, `roll_class_shape`,
  `effect_options`, `copy`); Pack: `copied`, `retier`, `station_sort`.
- StationView: `set_packs`, `set_preview`, `action_arg`, `reset_choice`, `screen_lines`,
  `screen_items` (Wandler-Optionen, Fräs-Raster), `hint_info`; StationBayBody zeichnet den Schirm
  (`Schirminhalt`, `screen_texts`), Taste und Lampe nach dem Zustand.
- scene_root: `_on_station_key` bucht, `_station_output` fliegt das Ergebnis von der Ausgabe ins
  Lager (`_fly_stamp_home`), verbrauchte Riegel verglühen über `_release_station_stick`;
  `WorkshopView.sync_station_preview` speist die Vorschau je Bild; der Info-Schirm fragt
  `StationView.hint_info`.
- Nebenbei behoben: `StampStick.arc_to`/`slide_to` riefen ihren Schluß im laufenden Tween-Schritt,
  ein `settle()` darin warf „Can't call custom_step() during another Tween step“ (`_finish_move`).

Tests `test/unit/test_station_actions.gd` (20), `test/integration/test_station_view.gd`,
`test_station_bay_body.gd`. Probe `tools/godot_station_actions_probe.gd` → Bilder
`E:/Generated Images/Fumble/stationen_welle3/`, `stationen_welle4/`.

Offen: Entlader und Seelenschmiede (Welle 5); der Wandler zeigt nach dem Würfeln seine Optionen,
bis der Stempel die Station verläßt oder die Runde endet - ein Verlassen ohne Wahl verfällt
den Wurf (gezahlt ist er).

### Welle 5 und 6 (2026-12-14)

Alle neun Stationen sind spielbar; außerhalb des Entladers gibt es keinen Entlade-Weg mehr.

- ENTLADER: die Taste GENAU/ENTLADEN der Bank ist gestorben (`mode_rect`, `set_discharge`,
  `discharge_mode`, `show_mode_info`, `PressBenchBody.KEYS` nur noch press/digits). Die vier Leser
  prägen genau (Seele und Klemme stecken weiter dort). Entlader-Stempel hängt `PressBenchView.plan()`
  hinter die Bank-Einträge (`set_discharge_uids`, Sitz Dock, `PRESS_BLIND`); PRÄGEN entlädt sie zusammen
  im Bank-Block (alle Ladungen, Ladungen² Schüsse, 1 Energie je Stempel). GameRun: Entlade-Einträge
  brauchen `station == DISCHARGER` (`"no_station"`), höchstens `PRESS_DOCK_SLOTS` 3 (`"too_many"`), sie
  zählen nicht als Leser; eine Prägung nur aus dem Entlader ist erlaubt. Der Schlitz lehnt Seelen
  (`"soul"`) und Sonderstempel ohne `blind_allowed` (`"blind_forbidden"`) ab (`discharge_refusal`), die
  Taste der Station bleibt dunkel, ihr Schirm nennt Schüsse und Energie. scene_root hält die Riegel bis
  zum Ende der Zeremonie (`WorkshopView.hold_station`, `_release_station_hold`), dann verglühen bzw.
  kehren sie heim. `Circuit.OVERLOAD` liegt nur aus, wenn der Entlader im Akt steht oder angeboten
  wird (`Circuit.NEEDS_STATION`, `GameRun.circuit_station_ready`).
- SEELENSCHMIEDE: Ziel ist ein beseelter Würfel des Bank-Blocks (Klick auf seine Fassung,
  `PressBenchView.socket_pressed` → `WorkshopView._on_socket_pressed`), ohne Seele `"soulless"`. Die
  Taste würfelt `STATION_SOUL_OPTIONS` 3 Seelen gleicher Seltenheit (ohne die alte, ohne Unikate im
  Besitz; weniger, wenn es weniger gibt; keine = `"no_souls"` vor dem Zahlen), kostet
  `STATION_SOUL_ENERGY` 1/2/3/4 nach Seltenheit beim Würfeln und gilt als benutzt; die Wahl ist frei,
  ersetzt die Seele (`pool_changed`), die Kugel zündet neu. Ohne Wahl verfällt der Wurf mit der Runde.
  Der Info-Schirm vergleicht vorher/nachher (`set_compare`).
- WELLE 6: der Schirm zeigt höchstens drei kurze Zeilen (`StationView._line_of`: Form · Wert ·
  Ladungen), die Taste trägt den echten Preis (`price_text`: „$12“, „2 Energie“, „frei“, Schredder
  „+n Energie“), die Lampe „1× je Runde“ bzw. „benutzt“. Kosten-Texte der `Station`-Records nennen
  die Zahlen. Lexikon: Kategorie „Stationen“ (`station:<id>`, Einlage, Ausgabe, Kosten, einmal je
  Runde, `Lexikon.STATION_FACTS`) und der Begriff „Station“; der PRESSE-Text nennt den Entlader.

Gemessen (1280 × 720, Werkstatt-Weitsicht, em je Label3D): Name 14,1–15,0, Tastenwort 16,3–21,8,
Preis 13,1, Lampe 12,0, Schirm-Zeilen 12,0–33,5 Bildschirm-px (vor der Kürzung: Lampe 9,7,
Fräsen-Zeilen 7,1). Einzig die „+“-Marken des Fräs-Rasters stehen bei 9,3–10,0 (ein Zeichen).
Bilder `E:/Generated Images/Fumble/stationen_welle5/`, `stationen_welle6/` (samt `masse.txt`),
Probe `tools/godot_station_w56_probe.gd`.

Balance (geprüft, nichts geändert): es steht immer nur EINE Station, die Kreisläufe Kopierer +
Schredder, Verschmelzer + Kopierer und Ladestation + Entlader gehen also nur über Akte hinweg, je
Runde ein Schritt. Kopierer → Schredder: eine Kopie hat 1 Ladung, ein 16-Zellen-Stempel bringt
geschreddert 6 Energie für $20 Kopie — höchstens einmal je Runde, kein klarer Exploit. Ladestation
→ Entlader: 2 Energie für +1 Ladung hebt die Entladung von 4 auf 9 Schüsse; gedeckelt bei 3 Ladungen.
Verschmelzer + Kopierer: drei Kopien (3 Runden, $18–60) ergeben eine Klasse höher mit 1 Ladung —
teurer als ein Paket. Kosten als GameRun-Konstanten, gehalten von `test/unit/test_station_welle5.gd`.

Offen: EINLAGE/AUSGABE-Beschriftung der Schlitze ist nicht gebaut; während der Entlade-Zeremonie
fordert der Schirm des Entladers kurz „Stempel einlegen“ (die Stempel sind gebucht, die Riegel stehen
noch).

### HOCHKANT und Debug-Knöpfe (2026-12-15, Spieler-Wünsche)
- Danach geändert: die Bucht ist so hoch wie die Matrix (y 2593,3–3146,0), der Info-Schirm 371,1 hoch,
  alles endet auf der Hub-Kante; die Maße unten sind Geschichte.
- Info-Schirm unter den Tasten (`PressBenchView.COLUMN_WORLD` 11,5, `INFO_COLUMN_UNITS` 50), darunter die
  Bucht (`WorkshopView.station_rect_for`). Gemessen (1280 × 720): Info 417,2 × 284,7 Display-px ab
  x 4175,5 | y 2166,4, Bucht 417,2 × 575,8 ab y 2462,5 (davor 898,5 × 296,3), unten bündig mit dem Lager.
- `StationView.layout`: oben Schild, darunter der Schirm über die volle Breite, unten links die Schlitze
  untereinander, rechts Taste, Lampe, Ausgabe; ohne Schlitze (Seelenschmiede) die Taste quer und keine
  Ausgabe. Der Schirmtext bricht um und nimmt den größten Grad aus `EM_STEPS`, bei dem alles paßt.
- Debug: „Stationen“ im Debug-Menü (`DebugStationsView`, neun Stationen und „Keine“) stellt die Station
  frei und unbenutzt hin und fährt an die Werkstatt. Über der Leiterbahn steht dafür ein eigener
  Debug-Knopf (`HubView.set_page_debug`): nach der Unterschrift ist die Werkbank gesperrt.
- Bilder `E:/Generated Images/Fumble/stationen_senkrecht_2026-12-15/`, Proben `tools/godot_station_w56_probe.gd`,
  `tools/godot_station_info_probe.gd`.
