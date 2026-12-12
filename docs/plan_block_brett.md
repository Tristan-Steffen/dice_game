# Plan: Der BLOCK ist das BRETT

Spieler-Entscheid 2026-12-11. Ein Stempel wickelt sich nicht mehr um den Würfel.
Die sechs Würfel des Blocks liegen als sechs SPALTEN zu je sechs Seiten nebeneinander
und bilden ein flaches 6 × 6-BRETT; der Stempel liegt darauf wie ein Puzzleteil.

## 1. Warum

Ein Würfel hat kein flaches Bild, in dem alle Nachbarn Nachbarn bleiben. Auf dem Kreuz
berührt die 6 am Ende der Reihe am echten Würfel die 4 und die 3, das Bild sagt es nicht.
Ein gewickelter Stempel sieht darum zerrissen aus, der Spieler muß im Kopf falten.
Auf dem Brett ist Umriß = Geist = Ergebnis.

## 2. Regel

- Brett: Spalte c (0–5) = Würfel c des Blocks (Pool-Index `row * 6 + c`), Reihe r (0–5)
  = Seiten-Index r des Würfels. Die Reihen-Ordnung ist fest und überall dieselbe
  („S1“ … „S6“); eine Seite wandert nie, wenn ihr Wert sich ändert.
- Eine Lage ist `{col, row, cell, turns}`: Stempel-Zelle `cell` liegt auf (col, row),
  der Stempel ist um `turns` Vierteldrehungen gedreht. Jede weitere Zelle liegt um ihren
  Versatz daneben. Gültig, wenn alle Zellen auf dem Brett liegen. Kein Abrollen, kein
  Umlauf über den Rand, nie gespiegelt.
- Senkrecht = mehrere Seiten EINES Würfels, waagerecht = dieselbe Reihe auf
  NACHBAR-Würfeln. Ein Stempel darf also mehrere Würfel treffen.
- Jede Zelle wirkt auf ihre (Würfel, Seite) nach den Kanalregeln von heute
  (`CardStamping._apply_cell`). Reihenfolge wie heute: erst alle Zellen, dann Faktor und
  Verdoppler, dann Operatoren, zuletzt Pfeile.
- PFEIL: zeigt auf die Brett-Nachbarzelle in seiner (mitgedrehten) Richtung — auch auf
  einen anderen Würfel. Außerhalb des Bretts = `FIZZLE_POINTER`. Regel sonst unverändert
  (hebt, wenn höher; Lötkolben addiert).
- SPIEGEL bleibt die Gegenseite DESSELBEN Würfels (`DieDefinition.opposite_face`).
- Operatoren, die „den Würfel“ meinen (z. B. `_spread_material`, `touched`), meinen den
  Würfel IHRER Zelle; `touched` wird je Würfel geführt.
- ENTLADEN: jede Stempelung nimmt eine zufällige GÜLTIGE Brett-Lage im Block (Spalte,
  Reihe, Drehung). Anzahl, Energie und Sperren unverändert.
- SEELEN-Karten unverändert (`die`).
- Würfel tauschen im Block (`swap_pool`) ordnet die Spalten um — das ist jetzt eine
  echte Entscheidung. Ein gehefteter Geist, dessen Spalten sich ändern, wird gelöst.

## 3. Welle 1 — das Brett (wird JETZT gebaut)

### data/ und core/
- `BossStamp`: neu `board_cells(col, row, cell, turns) -> Array[Vector2i]` (leer =
  ungültig; Brettmaß als Konstanten, z. B. `BOARD_COLUMNS`/`BOARD_ROWS` 6) und
  `board_pointer_target(col, row, cell, turns, i) -> Vector2i` ((-1, -1) = keiner),
  `board_placements()` = alle gültigen Lagen mit Zelle 0 als Anker.
- `CardStamping`: neu `apply_board(dice: Array, stamp, col, row, cell, turns, terms)`
  → `{valid, hits: [{slot, face}] je Zelle, targets, fizzled, touched: [{slot, face}]}`.
  `dice` = die sechs Würfel des Blocks in Spalten-Ordnung. Ungültig = nichts gebucht.
- `GameRun`: der Plan-Eintrag einer Stempel-Karte ist `{uid, mode, col, row, cell, turns}`
  (`die`/`face` nur noch für die Seele bzw. gestrichen). `_press_entry_error`,
  `press_plan_error`, `press_preview`, `press_cards` und der Schritt (`_stamp_step`)
  rechnen auf dem Brett; ein Schritt nennt seine Treffer je Zelle als (Würfel-Sitz, Seite).
  Die Blind-Lage würfelt Brett-Lagen.
- Gestorben, sobald kein Leser mehr da ist (vorher greppen, auch `tools/` und Tests):
  `faces_for`, `frames_for`, `FACE_FRAMES`, `roll_frame`, `face_of_normal`,
  `pointer_target`, `placements`, `CardStamping.apply` (alte Würfel-Fassung).
  Was noch gebraucht wird, bleibt.

### ui/ — `PressBenchView`
- Statt 3 × 2 Buchten EIN Brett: sechs Spalten nebeneinander, je Spalte von oben
  Fassung der Seele, sechs Zellen, Nummernschild. Zelle = Würfelkante (heute 72
  Display-px = 1,92 Welt); reicht die Bank-Höhe nicht, schrumpft nichts am Würfel —
  dann wird die Bank höher bzw. die Tastenzeile rückt (messen und im Bericht nennen).
  Links am Brett die Reihen-Marken „S1“–„S6“.
- Die Meldungen bleiben je Spalte (`bed_rect`/`socket_rect`/`plate_rect`/`name_rect`,
  `net_cell_rect(slot, face)`, `bay_state(slot)`), nur die Geometrie ist neu. Der Geist
  wird aus `board_cells` gerechnet und je Spalte in `bay_state` gemeldet — ein Stempel
  kann in mehreren Spalten zugleich stehen.
- `hover_cell(slot, face)`, `pin()`, `rotate()`, `ghost()`, `plan()` sprechen Brett-Lagen.
  Griff-Zelle unter dem Zeiger wie heute (`_grip`). Ungültig = rot wie heute.
- Texte: „Klick aufs Brett · Rad dreht“, Scheiben-Schild „GENAU · gelegt“ statt
  „GENAU · Würfel n“ (ein Stempel hat keinen einen Würfel mehr). Info-Schirm unverändert.
- Zeremonie: je Schritt blitzt jede getroffene Zelle (`struck(slot, face)` je Treffer).

### dice/ — `DieBloom`
- Die Platten stehen auf der Bank als SPALTE (Reihe r = Seite r, Ziffern aufrecht),
  nicht mehr als Kreuz. Eine Sechser-Reihe ist kein echtes Würfelnetz; darum: der
  Würfel klappt wie heute zum Kreuz auf und die Platten GLEITEN im selben Zug in die
  Spalte (ein zweiter Anteil, z. B. `set_line(share)`), zurück umgekehrt. Endzustand
  zuerst, `settle` setzt beide Anteile hart. Seele und `cell_center(face)`,
  `socket_offset()` folgen der Spalte.
- `DieNet.LAYOUT` bleibt unberührt: jedes 2D-Netz im Spiel (Grube, Auskünfte, Raster)
  bleibt ein Kreuz. Die Spalten-Ordnung bekommt EINE Quelle (z. B. `DieNet.LINE`).

### table/ — `PressBenchBody`
- Sechs Spalten-Betten statt Buchten, gebaut aus den gemeldeten Rects. Fuge, Fassung,
  Kontakte, Schild, Entlade-Farbe wie heute.

### `scene_root.gd`
- `_bench_bay_origin`, `_sync_bench_dice`, `_sync_bench_plates`, `_place_press_bench_body`,
  `_write_press_bench_hint`: Spalten statt Buchten, Bloom in Spalten-Lage. Ein Zustand,
  ein Abgleich, ein harter Weg bleiben, wie sie sind.
- Die Bank folgt `pool_changed` (Spalten-Tausch) im selben Bild.

### Tests und Probe
- Neu `test/unit/test_block_board.gd` (Lagen, Rand, Drehung, Pfeil-Ziel, Mehr-Würfel-
  Buchung, Spiegel, Faktor-Reihenfolge).
- Angepaßt: `test_card_stamping`, `test_press_cards`, `test_press_bench_view`,
  `test_die_bloom`, `test_press_bench_body` und was sonst die alte Lage nennt.
- Probe `tools/godot_block_board_probe.gd` → `E:/Generated Images/Fumble/block_brett_2026-12-11/`
  (Ruhe, Geist über zwei Würfel, ungültig am Rand, geheftet, Entladen, nach dem Prägen).

### Doku
- Root-`CLAUDE.md`: ein neuer Punkt *Der BLOCK ist das BRETT* (kurz, mit Maßen), der
  sagt, was an *Karten sind STEMPEL* und *Der Würfel BLÜHT AUF* Geschichte ist.
  `scripts/*/CLAUDE.md` wo betroffen.

## 4. Welle 2 — das Medium (Spieler-Entscheid 2026-12-11: „Fix, then Wave 2“)

**Zurückgenommen am 2026-12-12 (Spieler-Entscheid): Läufe 2a und 2b sind rückgebaut, es gilt der Stand nach Welle 1.**

Zwei Läufe nacheinander. Das UI-Wort bleibt vorerst „Karte“ bzw. „Stempel“; kein
Massen-Umbenennen von Texten oder Klassen (`Pack`, `DataCellView` behalten ihre Namen).

### Lauf 2a — Mängel, Halter, Prägeköpfe, Seelen-Kugel

**Mängel aus Welle 1**
- Die Reihen-Marken S1–S6 sind hinter den Platten der ersten Spalte verdeckt: weiter
  nach links bzw. als Körper-Schild auf dem Bett, in der Werkstatt-Weitsicht ganz lesbar.
- Das rechte Drittel der Bank ist leer: dort stehen künftig die HALTER (unten).

**Die WALZE stirbt, die HALTER stehen in der Bank**
- Der Streifen unter dem Vorrat verliert Walze, Scheiben und Scheiben-Schilder. Die drei
  Plätze der Prägung (`GameRun.PRESS_SLICES` 3, Logik `lay_card`/`take_card`/`slice_*`
  bleibt) sind drei HALTER „1 · 2 · 3“ im rechten Teil der Bank, über den Tasten. Jeder
  Halter ist so groß wie der Karten-Umriß; die Nummer ist die Präge-Reihenfolge.
- Im Streifen bleiben Ziffern-Matrix und INFO-SCHIRM; sie rücken zusammen (neu messen).
- Ablauf GENAU: Tipp auf eine Karte im Magazin → sie fliegt im Trage-Bogen in den
  nächsten Halter. Fährt der Zeiger übers Brett, schwebt der KOPF SELBST als Geist über
  den Zellen (der Körper verläßt den Halter, `scene_root` schreibt ihn je Bild; ungültig
  rot gesäumt). Klick heftet: der Kopf LIEGT auf seinen Zellen, daneben die Marke seiner
  Nummer. Rechtsklick/Tipp auf den gehefteten Kopf löst ihn zurück in den Halter. Rad
  dreht den Körper mit.
- Zusätzlich der ZUG: eine Magazin-Karte direkt aufs Brett ziehen = legen + führen;
  über einer gültigen Lage losgelassen ist sie geheftet, sonst liegt sie im Halter.
- ENTLADEN: die Köpfe bleiben in den Haltern; beim Prägen zerfallen sie in ihre Kacheln,
  die als Licht auf die gebuchten Zellen fallen (Buchung vor dem Licht).
- Der Plattenblitz und die Vorschau-Ziffern (grün) bleiben.

**Der PRÄGEKOPF ist der Körper der Karte** (`DataCellView`, Schnittstelle bleibt)
- Der Körper ist der UMRISS des Stempels: je Zelle eine Kachel, Kante `HEAD_CELL`
  (fest, so gewählt, daß JEDE Form samt Rand in den alten Karten-Umriß 1,62 × 1,08 ×
  `CASSETTE_SCALE` paßt — keine Fassung im Spiel ändert ihr Maß; gerechnet höchstens
  ~1,1 Welt). EINE Größe überall: Magazin, Paket, Öffnung, Theke, Belohnung, Halter, Brett.
- Kachel: dunkler Lack-Sockel mit Fase, oben die Wirkung groß (Augen „+3“, Material als
  seine Farbe/sein Zeichen, Rune als Futhark-Zeichen, ×n, Pfeil) in der Sortenfarbe;
  Kacheln eines Kopfs sind über einen flachen Steg verbunden. Güte/Größe weiter über
  `tier_tint`/`tier_energy`.
- LADUNGEN: 1–3 Lichter an einer Kante (belegt hell, verbraucht dunkel). Ausgebrannt:
  dunkel, bricht (der alte Ausbrenn-Weg bleibt der EINE Weg).
- Auf dem Brett ist `HEAD_CELL` kleiner als die Würfelkante (1,92): der Kopf liegt mit
  seinen Kacheln mittig auf den Zellen — beim Führen und Heften spreizt er sich auf die
  Brett-Teilung (ein Anteil, Endzustand zuerst). Das ist KEIN zweiter Maßstab: die Kachel
  bleibt gleich groß, nur ihr Abstand wächst.
- Die vier Datenträger (Onyx-Lochkarte, Kristall, Runenstein, Service-Modul) samt
  `CARRIER_*`, ihren `.glb` und Schalen-Shadern sterben, sobald kein Leser mehr da ist.
  Die 2D-Fläche (`StampShapeView`, `StampNetOven.face_texture`) bleibt für 2D-Bilder.
- Karten ohne Stempel (Katalysator, Blaupause u. ä.): EINE Sonder-Kachel in Violett mit
  ihrem Zeichen.
- SEELEN-Karte: eine KUGEL in der Farbe ihrer Seele in einem kleinen Messing-Käfig
  (Optik wie die Seele am `DieBloom`), im Karten-Umriß. Geist und Heftung: die Kugel
  schwebt über bzw. sitzt in der FASSUNG der Spalte; der Einschlag zündet wie heute.
- Die Karten-Pakete (`CardPackView`, Treppe der Optionen) und die Öffnung im Hub zeigen
  Köpfe; prüfen, daß nichts durch Hüllen ragt.

**Tests und Probe**: betroffene Tests anpassen, neu je ein Test für Kopf-Geometrie
(jede Form paßt in den Umriß, Kachelzahl = Zellzahl, Ladungs-Lichter) und Halter.
Probe `tools/godot_stamp_head_probe.gd` → `E:/Generated Images/Fumble/praegekoepfe_2026-12-11/`
(Magazin, Halter, Geist über zwei Würfeln, geheftet mit Marke, Entladen, Seele in der
Fassung, Theke mit Paket, Öffnung im Hub).

### Lauf 2b — der SETZKASTEN ersetzt das Umlaufregal

- EIN Kasten auf dem Platz von Walzen-Streifen-Rest und Magazin (so tief wie nötig,
  unten höchstens bis zur heutigen Magazin-Unterkante; der Streifen mit Matrix und
  Info-Schirm darf dafür schmaler werden oder neben die Bank rücken — messen).
- Vier REIHEN = die vier Sorten (`Pack.SHELF_ORDER`: Zahl, Material, Rune, Sonder — „die
  Sorte ist der Platz“ bleibt), in jeder Reihe die Karten nach Zellzahl, dann
  Typ-Sortierung. Jeder Platz ist ein Karten-Umriß; so viele Plätze je Reihe, wie die
  Breite trägt (Ziel: mindestens 8 sichtbar je Sorte statt 4).
- Mehr Karten als Plätze: die Reihe rollt WAAGERECHT (Rad über der Reihe, Zug an der
  Reihe; rastet auf ganze Plätze; ein kleiner Schieber unter der Reihe zeigt den Stand).
  Unbegrenzt wie heute.
- Fenster `TypeCaseView` (ui/) malt nichts und MELDET Rects (Reihe, Platz, Leiste,
  Schieber) und trägt Tipp/Zug/Hover; Körper `TypeCaseBody` (table/): Klavierlack-Rahmen
  mit Stahl-Fase, je Reihe ein flaches Bett mit Lichtkante in der Sortenfarbe, links das
  Schild „Zahl 8“ (Name + Gesamtzahl), je Platz eine flache Mulde. Keine Gruben, keine
  Lamellen, kein Schacht.
- Lieferung: liegt der Zielplatz im Fenster, landet die Karte dort, sonst am Rand ihrer
  Reihe; die Reihe rollt nicht von selbst.
- Gestorben, sobald ohne Leser: `PackDrawerView`, `ShelfStackView`, `MagazinTrayDress`,
  `PackPitView` (falls nur vom Magazin gebraucht), die Magazin-Gruben (`magazin_pit`,
  `PIT_MAGAZIN_TAIL0`; `MAX_PITS` und die Shader-Felder bleiben unberührt, die Plätze
  werden nur frei), die `shelf_*`-Schnittstellen — ersetzt durch die des Kastens.
  Kamera-Rahmen, Klickzonen, `_wheel_shelf`, „Im Magazin: n“, Hervorhebung der Sorte
  bei einer Karten-Öffnung und die Belohnungs-Flüge ziehen um.
- Tests anpassen/neu (`test_type_case_view`, `test_type_case_body`), Probe
  `tools/godot_type_case_probe.gd` → `E:/Generated Images/Fumble/setzkasten_2026-12-11/`
  (leer, gemischt gefüllt, übervoll gerollt, Lieferung, Karten-Öffnung im Hub daneben).

### Doku (beide Läufe)
Root-`CLAUDE.md`: neue Punkte *PRÄGEKÖPFE und HALTER* und *Der SETZKASTEN*, die sagen,
was an Datenträgern, Walze und Umlaufregal Geschichte ist; Ordner-`CLAUDE.md` wo betroffen.

## 5. Lauf-Regeln für den Agenten

- Godot: `E:/Godot/Godot_v4.7-stable_win64_console.exe`, IMMER im Vordergrund mit
  Bash-`timeout`, nie `run_in_background`, kein `sleep`-Polling.
- Während der Arbeit nur EINZELNE Skripte: `-gdir=res://test/unit` bzw.
  `res://test/integration` plus `-gselect=<name>`. Die VOLLE Suite genau EINMAL am Ende.
- `--import` einmal nach neuen `class_name`s.
- Jede Probe und jeder Boot mit `--quit-after N`, off-screen (`--position 4000,2400`).
- Nach Änderungen an `scene_root.gd` einmal headless booten (`--quit-after 200`).
- Im Suiten-Log nach `Ignoring|Parse Error|SCRIPT ERROR` greppen, bevor eine Zahl
  genannt wird.
- Kommentare: kurze deutsche Einzeiler, nur wo eine Regel nicht offensichtlich ist.
- Nicht committen.
