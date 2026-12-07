# Plan: Der VORRAT ist ein LADESTREIFEN (2026-12-03)

Spieler-Wahl „B3“ aus drei Blender-Entwürfen (`tools/blender_pool_variants.py`, Variante `b3`;
Bilder `E:/Generated Images/Fumble/wuerfel_vorrat_entwuerfe_2026-12-03/runde3/b3_schraeg.png`,
`b3_runde.png`, `b3_oben.png` — VOR dem Bauen ansehen, sie sind die Vorlage für Form und Farbe).

Der Würfel-Vorrat ist das letzte große Stück des Tisches ohne eigenes Gerät: ein nacktes Feld mit
schwebenden Würfeln. Er wird ein BAUTEIL wie Chip-Tray, Glücks-Station und Magazin — ein
Schlitten aus Reihen-LAMELLEN zwischen zwei Schienen, vorn die BRÜCKE über der Mündung, je Sitz
eine SITZ-KACHEL (Nummer + Zustand), unten rechts der ZÄHLER.

**Diese Welle ändert KEINE Mechanik und keine Buchung.** Sitz-Plan, Zurren, Träger-Vorrücken,
Schluck, Ablage, Rundenende, Raster, Zwang, Paket-Zuordnung und Labor bleiben, wie sie sind. Neu
sind nur Körper und ein Abgleich, der ihren Zustand je Bild aus dem liest, was schon da ist.

## 0. Was heute steht (gelesen, nicht geraten)

- `DiceTrayView` (dice/, `scenes/dice_pool_tray.tscn`): `rows` 5 × `columns` 6, Sitz i = Zeile
  `i / columns`, Zeile 0 liegt bei Welt +X (= Bild-oben), Spalten laufen längs Welt +Z
  (= Bild-rechts), Teilung `SPACING` 2,94. Je Sitz ein `StasisEmitter` auf der Tischfläche und ein
  Würfel auf `FLOAT_HEIGHT` 2,22. `ensure_capacity` läßt die SPALTEN wachsen (Ausziehtisch) —
  jede Rechnung mißt darum an `rows`/`columns` des Trays, nie an festen Zahlen.
- `scene_root`: `_pool_field()` (Raster plus `TRAY_PIT_SEAM` = halbe Teilung ringsum) ist der
  Grundriß des Lochs `TableScreen.PIT_POOL`. Im Laden STEHT der Vorrat auf der bündigen Anzeige
  (`_pool_standing`), mit dem Zurren fährt `pool_tray_view` als Cargo auf `POOL_PARK_DEPTH`
  hinab (`_sink_pool_tray`), und der Träger rückt reihenweise nach +X UNTER den Tisch vor
  (`_sync_carrier_shift`, `_carrier_home`/`_carrier_park`) — das Loch bleibt stehen. Die Mündung
  ist also die +X-Kante des Lochs, und die vorrückende Reihe verschwindet dort unter dem Tisch:
  es braucht KEINEN Platz auf dem Deck dahinter.
- Die Glas-Ansicht senkt denselben Knoten tiefer und legt einen Schirm darüber
  (`_pool_shaft_on`, `_deck_glass`).

## 1. Die Körper

Zwei Klassen in `scripts/table/`, prozedural gebaut wie `ChipTrayDress`/`LuckStationBody`
(deren Stil, Materialien und Bau-Helfer zuerst lesen und wiederverwenden):

### 1a. `PoolFeederSled` — der SCHLITTEN (fährt mit dem Träger)

Kind von `pool_tray_view` (er sinkt, rückt vor und steigt also von selbst mit).

- Je Zeile des Trays EINE Lamelle: dunkle, gebürstete Metallplatte über die ganze Zeile
  (Spalten × Teilung, etwas Luft zur Schiene), in Reihen-Richtung knapp eine Teilung tief, mit
  hellen Lippen vorn und hinten. FLACH: sie liegt im Laden AUF der bündigen Anzeige, ihre
  Unterseite also knapp über Tray-lokal y = 0, ihre Oberseite so niedrig wie möglich.
- Je Sitz ein NAPF: dunkle Scheibe und Leuchtring um den `StasisEmitter`. Der Emitter bleibt
  (Puck, Iris, Säule), er sitzt aber AUF der Lamelle: `DiceTrayView` bekommt dafür einen
  Emitter-Hub (Default 0, die Warteschlange bleibt Zahl für Zahl unverändert), die Würfelmitte
  bleibt auf `FLOAT_HEIGHT`.
- Je Sitz eine SITZ-KACHEL in der LÜCKE zur linken Nachbarspalte (zwischen zwei Näpfen, bei der
  ersten Spalte im Saum): Rauchglas, Rahmen und Nummer (`Label3D`, Würfel-Schrift
  `DieFaceDisplay.NUMBER_FONT`, Sitz i trägt „i + 1“) leuchten in der Zustandsfarbe, ein kurzer
  Lichtsteg bindet sie an ihren Napf. In der Lücke bleibt sie aus der schrägen Kamera lesbar; auf
  einer Lippe verdeckte sie der eigene oder der vordere Würfel.
- HINTER der letzten Zeile so viele LEERE Lamellen wie Zeilen (blanke Kacheln, dunkle Näpfe):
  rückt der Träger vor, zeigt das Loch hinten nie die nackte Plattform. Liegen dort Ablage-Sitze
  (`_ablage_seats`, sie haben keinen Körper), bleiben die Lamellen trotzdem leer.
- `ensure_capacity` ändert die Spaltenzahl: der Schlitten baut dann neu (ein Schlüssel aus
  `rows`/`columns`, gefragt im Abgleich).
- EIN Schreiber `seat(states: Array, hard := false)`: je Sitz ein Zustand (siehe 2), idempotent,
  schreibt nur Materialien/Farben, baut nichts neu. Ringe und Kacheln teilen Materialien je
  Zustand, nicht je Sitz.

### 1b. `PoolFeederFrame` — die FASSUNG (steht fest auf dem Deck)

Kind von `scene_root`, gestellt aus `_pool_field()` am HEIMAT-Ort (nie am Körper gemessen).

- Zwei SCHIENEN aus Stahl längs der Reihen-Richtung an den beiden Z-Kanten des Lochs, mit
  Zahnstange an der Innenseite und je Zeile einer REIHEN-LAMPE obenauf.
- Die BRÜCKE quer über der +X-Kante (Mündung): niedriger Stahlbalken (im Entwurf ein Drittel
  flacher als der erste Wurf, er darf die vorderste Reihe aus der schrägen Kamera nicht
  verdecken), darunter ein Lichtstrich, je Spalte eine Gabel-Lichtschranke, obenauf der ZEIGER.
- Der ZÄHLER unten rechts unter dem Feld: Schrift „UNBENUTZT“ und ein Fenster mit der Zahl
  (Bau wie die Zahlenfenster der Glücks-Station), links der Bestückungsdruck „VORRAT“.
- EIN Schreiber `seat(state: Dictionary, hard := false)`: `count`, `live` (Runde läuft),
  `next_row`/`next_col` (−1 = kein Zeiger), `rows`/`columns`.

**Platz ist GEMESSEN, nicht angenommen.** Rechts neben dem Pool steht eine Fuge weiter die
VORSCHAU, darunter eine Naht tiefer die Nummern der Walze, links und oben anderes Möbel. Vor dem
Bauen messen (Probe), wie viel Deck an jeder der vier Kanten frei ist, und Schienen, Brücke und
Zähler so bemessen, daß nichts in fremdes Möbel, ein fremdes Loch oder eine fremde Klickzone
ragt; reicht der Platz an einer Kante nicht, wird das Teil schmaler oder rückt auf den Rand des
eigenen Lochs — das Layout der Werkstatt (`drum_layout`) wird NICHT verschoben. Paßt der Zähler
nicht unter das Feld, sitzt er am unteren Ende der rechten Schiene. Die gemessenen Maße stehen
am Ende im Bericht und in der Doku.

Im Deck (`PcbDeckView`, `TableScreen.bake_deck`, `set_deck_quiet_rects`) darf unter Schienen,
Brücke und Zähler kein Bestückungsdruck und keine Leiterbahn durchlaufen, die dann halb verdeckt
wäre — prüfen, wie der Vorrat dort heute gemeldet ist, und die Fassung ebenso melden.

Über der Anzeigeebene darf die Fassung stehen; UNTER dem Tisch steht nichts von ihr im Loch.
Zwei Teile teilen nie eine Fläche (kein Flimmern) — ein Test sucht das wie bei `CardPackView`.

## 2. Die ZUSTANDS-SPRACHE (je Sitz EINE Farbe)

Gelesen je Bild aus dem, was schon gebucht ist; nichts davon ist ein neues Bit.

| Zustand | Wann | Ring + Kachel |
|---|---|---|
| DA | ein Würfel sitzt (der Sitz zeigt ihn) | Tray-Farbe, ruhig |
| NÄCHSTER | Runde läuft: der erste belegte Träger-Sitz | Gold, hell |
| GEWÄHLT | sein Würfel steht/fliegt auf dem Podest (`_bench_die`, `_bench_homing`) oder ist angeheftet | Gold |
| ERSATZ | Würfel-Paket: eine Option liegt als Entwurf auf diesem Sitz | Rot (die Farbe des roten Saums aus `_sync_assign_bodies`) |
| LABOR | sein Würfel liegt im Labor (`run.labor_dice()`), oder er ist dort als Einsatz gewählt | die Farbe, die das Labor dafür schon nutzt (`LABOR_PICK_RIM` bzw. die des Labors), sonst Bernstein |
| LEER | gezogen bzw. kein Würfel | dunkel |

Vorhandene Farb-Konstanten wiederverwenden, keine zweite Quelle anlegen. Die Tray-Farbe bleibt
`DiceTrayView.tray_color`. Die Reihen-Lampe einer Schiene: Gold in der Zeile des NÄCHSTEN,
ruhig, wo Würfel sitzen, dunkel in leeren Zeilen. Der Zeiger der Brücke steht über der Spalte
des NÄCHSTEN. Der Lichtstrich der Mündung leuchtet hell, solange die Runde läuft, sonst gedimmt.

Der ZÄHLER zählt die Sitze, die gerade einen Würfel zeigen (Laden: der Vorrat ohne Podest- und
Labor-Würfel; Runde: was noch im Träger sitzt).

`scene_root._sync_pool_feeder()` ist der EINE Abgleich je Bild (neben `_sync_pool_die_effects`
aufgerufen): er rechnet die Zustände, ruft `seat` an beiden Körpern und stellt die Fassung neu,
wenn sich `_pool_field()` geändert hat. Ungesehen und nach dem Laufwechsel hart. Solange das
RASTER liegt (`_deck_glass`), sind Ringe und Kacheln des Schlittens STUMM (dunkel) wie die
Würfel-Effekte — sie schienen sonst durch den Schirm; die Fassung bleibt.

## 3. Was dabei stirbt bzw. bleibt

- Das alte `TrayMesh` der Pool-Szene (Boden und vier Wände): prüfen, ob es heute sichtbar ist;
  wenn ja, ersetzt es der Schlitten (in der Szene entfernen oder verbergen, die Warteschlange
  nicht anfassen).
- `StasisEmitter` bleibt unverändert.
- Spiegelung: der versenkte Vorrat spiegelt nicht (`ScreenReflection.set_reflective`) — der
  Schlitten ist sein Kind und folgt dem; die Fassung steht über der Fläche und darf spiegeln.

## 4. NICHT in dieser Welle (bewußt offen)

- Die Lichtspur Vorrat → Warteschlange (ein neuer Ader-Zug im Deck-Routing).
- Der ZWANG in der Grammatik der Würfel-Pakete (Ziehen/Tippen auf einen Sitz statt Raster).
- Auskunft am Sitz (Seiten-Lampen) und das Schicksal des Rasters.
- Die sichtbare Ablage.

## 5. Tests, Probe, Doku

- `test/integration/test_pool_feeder.gd`: Lamellen = Zeilen + leere dahinter; je Sitz Napf und
  Kachel mit der Nummer i + 1; `seat` ist idempotent und setzt je Zustand die erwartete Farbe;
  neue Spaltenzahl baut neu; keine geteilten Flächen; die Warteschlange hat keinen Emitter-Hub.
- Die reine Zustands-Rechnung (Eingaben → Zustand je Sitz, Zähler, Zeiger) liegt als statische
  Funktion in einer der beiden Klassen und wird OHNE `scene_root` geprüft.
- Sichtprobe `tools/godot_pool_feeder_probe.gd` → `E:/Generated Images/Fumble/
  vorrat_ladestreifen_spiel_2026-12-03/`: Laden weit (Werkstatt-Weitsicht), Pool-Station, ein
  gewählter Würfel auf dem Podest, Runde mit vorgerücktem Träger, Raster offen. Die Bilder
  ANSEHEN und gegen die Vorlage halten; was nicht stimmt, nachziehen.
- Doku: ein kurzer Punkt in der Wurzel-`CLAUDE.md` (Globale Invarianten, Stil der Nachbarn, mit
  den gemessenen Maßen) und ein Abschnitt in `scripts/table/CLAUDE.md` bei *Die WÜRFEL-BÜHNE*.
  Kommentare im Code: kurze deutsche Einzeiler, nur wo eine Regel nicht aus dem Code spricht.

## 6. Lauf-Regeln (verbindlich)

- Godot: `E:/Godot/Godot_v4.7-stable_win64_console.exe`. JEDER Lauf im VORDERGRUND mit
  Bash-`timeout`, NIE `run_in_background`, kein `sleep`-Polling. Jede Probe und jeder Boot mit
  `--quit-after N`, Proben off-screen (`--position 4000,2400`, `--resolution 1280x720`).
- Während der Arbeit nur EINZELNE Testskripte per `-gdir=res://test/integration -gselect=<name>`;
  die VOLLE Suite genau EINMAL am Ende (Timeout 600 s). Danach das Log auf
  `Ignoring|Parse Error` prüfen — ein kaputtes Skript wird sonst still übersprungen.
- `--import` genau einmal, nachdem die neuen `class_name`s angelegt sind.
- `scene_root.gd` wird von keinem Test geparst: nach Änderungen daran einmal booten
  (`--headless --quit-after 200`) und das Log auf Fehler lesen.
- Im Arbeitsbaum liegen FREMDE, nicht eingecheckte Änderungen (u. a. in `scene_root.gd`,
  `table_screen.gd`, mehreren `ui/`-Dateien): nichts davon zurücksetzen, nichts stashen, kein
  `git checkout`/`reset`, KEIN Commit und kein Push.
- Nach jeder Phase die eigenen Dateien auf zerdrückte Escapes prüfen (`\`-Fortsetzungen, die zu
  Tab-Läufen wurden; `\n` in Strings, das ein echter Zeilenumbruch wurde).
