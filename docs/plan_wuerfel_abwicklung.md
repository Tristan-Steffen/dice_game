# Plan: Der Würfel BLÜHT AUF — die physische Die-View der Prägebank (UMGESETZT 2026-12-09)

Spieler-Entscheid 2026-12-09. Entwurf und Bildfolge: `tools/godot_die_unfold_probe.gd` →
`E:/Generated Images/Fumble/wuerfel_abwicklung_2026-12-09/`. Die Probe ist die VORLAGE für
Bewegung und Geometrie (Scharniere, Kugel-Weg, Aufrichten der Ziffern), nicht für den Stil.

## 1. Ziel

Wird ein Block gewählt (Tipp auf einen Vorrats-Würfel, aufs Seitenband oder eine Raster-Zelle),
fliegen seine sechs Würfel im Trage-Bogen vom Vorrat in die PRÄGEBANK. Dort zerlegt sich jeder
Würfel selbst: seine Seitenwände schwenken an den oberen Kanten hoch, bis alle sechs Seiten als
Kreuz flach liegen — der aufgeklappte Würfel IST sein Netz. Die Seele wandert als leuchtende
Kugel aus der Würfelmitte in eine Fassung in der freien Ecke oben links. Das Kreuz senkt sich
auf ein Kontaktbett und rastet ein. Abgewählt läuft alles rückwärts, die Würfel fliegen heim.

Leitsatz des Spielers: so wenig Schirme wie möglich, alles ist ein physischer Körper, der
Auskunft trägt, und sieht aus wie Teil einer Hightech-Maschine.

Damit sterben:
- die sechs gemalten 2D-Netze der Prägebank (`PressBenchView._rebuild_nets`, `_draw_marks`),
- die BLOCK-ANSICHT im Hub ganz (`scene_root._open_block_view` und Verwandte,
  `PackChoiceView.open_block`/`block_mode`/`block_dice` samt allem, was nur ihr dient, die
  Block-Teile von `AuslageBody`). Der Hub zeigt nur noch Paket-Öffnungen.

## 2. Feste Regeln (nicht verhandelbar)

- **EINE Größe je Ding**: die Platten sind die echten Würfelseiten in `DiceTrayView.DIE_SCALE`.
  Die Netz-Zelle der Bank ist darum GENAU eine Würfelkante breit (`scene_root._die_edge_px()`,
  gemessen ~72 Display-px), ohne Fuge (die Fuge ist der Spalt zwischen den Platten). Paßt das
  nicht in die Bank-Höhe (= Pool-Höhe), weicht die HINWEIS-Zeile aus der Bank in den Streifen
  darunter und die Bucht-Ränder schrumpfen; nie die Platten.
- **Die Lage im Kreuz ist die des 2D-Netzes**: dieselbe Seite in derselben Zelle wie
  `DieNetView.cell_position(face, cell)`, sonst stimmen Stempel-Lagen (`BossStamp.faces_for`)
  nicht mehr mit dem Bild überein. Die Seite der Kreuz-Mitte liegt am Würfel OBEN, die
  Scharnier-Kette folgt den Zell-Nachbarschaften. Ziffern, Runen und Pfeile richten sich beim
  Aufklappen auf (wie in der Probe), damit sie lesen wie im 2D-Netz.
  Schichtenregel: `dice/` darf `ui/` nicht importieren. Liegt die Zell-Tabelle nur in
  `DieNetView`, zieht sie als EINE Quelle nach `data/` (z. B. neben `BossStamp.FACE_FRAMES`),
  und `DieNetView` liest sie von dort. Ein Test hält fest: jede Scharnier-Kante verbindet zwei
  am Würfel benachbarte Seiten, und jede Zelle trägt die Seite von `cell_position`.
- **Ein Würfel wird nie zweimal gezeigt**: solange ein Würfel in der Bank liegt oder fliegt, ist
  sein Pool-Sitz leer (das Muster `_block_view_holds` → `DiceTrayView.seat_shows`).
- **Endzustand zuerst, EIN Schreiber, EIN harter Weg**: der Zustand „welcher Block liegt in der
  Bank“ wird zuerst geschrieben, die Fahrt folgt. Auf- und Zuklappen ist eine REINE Funktion
  eines Anteils 0..1 (wie `_pose(t)` der Probe); ein abgebrochener Tween schuldet nichts.
  `_bench_dice_home_hard()` setzt alle Würfel ohne Fahrt geschlossen auf ihre Sitze.
- **ui/ faßt nie Körper an**: `PressBenchView` rechnet und MELDET (Rechtecke, Zustand je Bucht),
  die Körper gehören `scene_root`.
- **Buchung vor dem Licht**: PRÄGEN bucht wie bisher zuerst über `press_cards`, dann spielen die
  Platten die Schritte.
- **Bewegungs-Gesetz**: Pool ⇄ Bank ist ein Spieler-Zug und fliegt als Trage-Bogen über dem
  Tisch.

## 3. Bausteine

### 3.1 `DieBloom` (dice/, neu) — der aufklappbare Würfel

Ein `Node3D`, das einen Würfel aus `DieBuilder.build()` hält und seine sechs Seiten-Quads an
Scharnier-Knoten hängt (Vorlage: `_rig`/`_pose` der Probe).

- `setup(def: DieDefinition)`, `apply_definition(def)` (auch mit Vorschau-Werten),
- `set_open(share: float)` — die reine Pose 0 = Würfel, 1 = flaches Kreuz. Phasen wie in der
  Probe: Wände schwenken, Kugel wandert, Kreuz senkt sich um `drop`, Ziffern richten sich auf.
  Der Aufrufer gibt die Schwebehöhe und die Ruhehöhe (Bett) vor.
- `open(time)`, `close(time)` → Tween über `set_open`; `settle(open: bool)` hart.
- `is_open()`, `opening()`.
- Je Seite: `set_plate_lift(face, lift)` (Geist hebt Platten wie Tasten),
  `set_plate_rim(face, color, energy)` / `reset_plate(face)`, `strike(face)` (kurzer Schlag nach
  unten und zurück, für die Präge-Zeremonie), Vorschau-Ziffern über die vorhandenen
  `DieFaceDisplay.set_face_value_at`/`set_face_number_tint`/`reset_number_tints`.
- `cell_center(face) -> Vector3` lokal im offenen Zustand, `socket_offset() -> Vector3`.
- Das HERZ: eine leuchtende Kugel in der Seelenfarbe mit feinem Käfig; geschlossen in der
  Würfelmitte (unsichtbar im Körper), offen in der Fassung. Ohne Seele gibt es keine Kugel.
- Plattenkörper: dünne Platte unter jeder Seite, Lichtkante in der Kantenfarbe des Würfels
  (Seele bzw. neutral), kleine Scharnier-Knöchel. Geschlossen zeigt der Würfel seinen normalen
  Rahmen (Füllung, Balken, Kappen), offen die Platten.
- Lichtlache, Seelen-Funken und Emitter sind in der Bank aus.

### 3.2 `PressBenchBody` (table/, neu) — das Bett der Bank

Gebaut aus den gemeldeten Rechtecken von `PressBenchView` (`setup(parts, to_world)`), EIN
Schreiber `seat(state)`, `settle_hard`. Sprache der übrigen Bauteile (Klavierlack, Stahl-Fase,
Messing, Lichtkante — siehe `PoolFeederFrame`, `MagazinTrayDress`, `LuckStationBody`):

- ein Lackrahmen um die sechs Buchten,
- je Bucht ein kreuzförmiges KONTAKTBETT (sechs Felder mit Federkontakten, Lichtfuge zwischen den
  Feldern: dunkel = leer, an = eingerastet, Farbe der Seele bzw. neutral),
- je Bucht die FASSUNG der Seele in der Ecke oben links (Ring, darunter graviert Kürzel und
  Ordnungszahl aus `Essence.symbol_of`/`number_of`; ohne Seele dunkel),
- je Bucht ein kleines graviertes Schild mit der Würfel-Nummer (ersetzt den 2D-Namen),
- das Deck darunter ist ein ruhiges Feld (`TableScreen.set_deck_quiet_rects`).

Die Probe ist beim Bett bewußt grob; hier liegt die eigentliche Gestaltung. Es soll wie ein
Abtast-Sockel einer Maschine lesen, nicht wie schwarze Kacheln.

### 3.3 `PressBenchView` (ui/) — rechnet und meldet

- Layout: Zelle = übergebene Würfelkante, keine Zell-Fuge; Buchten ohne gemalte Kachel. Neue
  gemeldete Teile je Bucht: `bed_rect(i)`, `socket_rect(i)`, `plate_rect(i)` (Nummern-Schild).
  Die HINWEIS-Zeile zieht, wenn nötig, in den Streifen.
- Die 2D-Netze, ihre Marken und die gemalten Bucht-Flächen sterben. Treffer-Rechnung
  (`cell_at`, `net_cell_rect`), Geist, Heften, Plan, Umschalter, Zeremonie-Takt bleiben.
- Neu `bay_state(i) -> Dictionary`: der gezeigte Würfel (ORIGINAL bzw. ERGEBNIS-Vorschau),
  geänderte Seiten, Geist-Seiten samt Gültigkeit, je angehefteter Scheibe ihre Seiten, die
  gerade schlagenden Seiten der Zeremonie. Daraus schreibt scene_root die Platten.
- Die Hinweis-Zeile bleibt der EINE Schirm der Bank.

### 3.4 `scene_root` — Flug, Abgleich, Abbau der Hub-Ansicht

- EIN Zustand „Block in der Bank“ (Reihe, Generations-Marke) und EIN Abgleich je Bild
  `_sync_bench_dice()`: gewünscht ist `press_bench.block_row()`, solange die Würfel dort liegen
  dürfen; sonst heim. Die alten Flüge der Block-Ansicht (`_block_view_ghosts`, `_arc_block_die`,
  `_send_block_dice_home`, `_block_view_holds`) sind die Vorlage und werden dafür umgebaut.
- Ablauf hin: sechs Würfel gestaffelt im Trage-Bogen über ihre Bucht, dann `open()`; alle
  zusammen in ~0,6 s nach der Landung offen. Ein Klick springt ans Ende. Zurück: `close()`,
  dann Heimflug. Block-Wechsel: die alten fliegen heim, während die neuen kommen.
- Wo sie liegen dürfen: dieselben Bedingungen wie bisher für das Rühren am Vorrat
  (`_pool_standing`, kein Raster, kein Zwang, keine Öffnung, kein Einbau, keine Deal-Wahl).
  Braucht das Spiel den Block (Zurren, Rundenbeginn/Wurf, Raster, Würfel-Paket, Laufwechsel),
  gehen sie HART heim, bevor irgendwer die Pool-Sitze liest. Die gesteckten Karten und der Plan
  der Bank bleiben dabei, wie heute.
- Je Bild schreibt `_sync_bench_plates()` aus `bay_state(i)`: Vorschau-Ziffern grün, Geist
  (Platten gehoben, Saum in Geist-Farbe, rot wenn ungültig), angeheftete Lagen (Saum gold),
  Schlag der Zeremonie (`strike`), danach der neue gebuchte Stand.
- Tipp aufs Seitenband = `_bench_show_block` (wie der Tipp auf einen Würfel); derselbe Reiter
  oder Rechtsklick an der Werkstatt wählt ab (`bench.clear()` nur, wenn keine Karte steckt —
  sonst bleibt der Block, wie heute geregelt; prüfen und beibehalten).
- Die Schale, das Magazin und der Streifen behalten ihre Plätze; ändert die Bank ihr Maß,
  rücken sie über `WorkshopView.drum_layout` mit. Kamera-Rahmen der Werkstatt prüfen.
- Abbau: `_open_block_view`, `_close_block_view(_hard)`, `_sync_block_view`,
  `_handle_block_view_input`, `_frame_block_view`, `_toggle_block_view`, `_block_tap_live`
  (der Tipp bleibt, sein Ziel wechselt), die Block-Zweige in `PackChoiceView` und `AuslageBody`,
  die benannte Ausnahme BLOCK-ANSICHT unter *Sichtbar heißt bedienbar*.

## 4. Reihenfolge

1. Zell-Tabelle als EINE Quelle (falls nötig nach `data/`), `DieBloom` samt Test
   `test/integration/test_die_bloom.gd` (Pose 0/1, Seiten oben, Zellen = Netz, Nachbarschaft,
   Kugel-Ort, harter Weg) und einer Sichtprobe mit EINEM Würfel.
2. `PressBenchView` umbauen (Layout, Meldungen, `bay_state`), `PressBenchBody` bauen, Tests
   `test_press_bench_view` anpassen, `test_press_bench_body` neu.
3. `scene_root`: Flug, Abgleich, Platten-Schreiber, harte Wege; Hub-Block-Ansicht abbauen;
   tote Tests und Proben entfernen.
4. Sichtprobe im Spiel (`tools/godot_press_bench_game_probe.gd` erweitern oder neu):
   Ruhe ohne Block, Ankunft, offen, Geist, angeheftet, ERGEBNIS, Schlag, Würfel ohne Seele —
   an der Werkstatt-Weitsicht bei 1280 × 720. Bilder nach
   `E:/Generated Images/Fumble/wuerfel_abwicklung_spiel_2026-12-09/`. Ansehen und nachbessern.
5. CLAUDE.md (Wurzel: Punkt *Karten sind STEMPEL* ergänzen, neuer kurzer Punkt *Der Würfel
   BLÜHT AUF*, Ausnahme BLOCK-ANSICHT streichen, alte Punkte zur Block-Ansicht als Geschichte
   markieren) und die Ordner-Dateien (`dice/`, `table/`, `ui/`) nachziehen; diesen Plan mit
   „UMGESETZT“ und einem Abschnitt „Stand und Offenes“ abschließen.
6. `--import` einmal (neue Klassen), volle Suite EINMAL, headless Boot.

## 5. Nicht Teil dieser Welle

- Das Herz im GESCHLOSSENEN Würfel sichtbar machen (Vorrat, Grube).
- Würfel-Tausch innerhalb des Blocks direkt zwischen den Buchten.
- Die Matrix, die Walze und PRÄGEN als Körper.
- Balance.

## 6. Lauf-Regeln für den Agenten (bindend, aus CLAUDE.md)

- Godot: `E:/Godot/Godot_v4.7-stable_win64_console.exe`. JEDER Lauf im VORDERGRUND mit
  Bash-`timeout`, IMMER `--quit-after N`; Proben mit `--resolution 1280x720 --position 4000,2400`.
  NIE `run_in_background` für Godot, kein `sleep`-Polling, nie zwei Godot-Prozesse zugleich.
- Arbeitsschleife: EIN Testskript per
  `--headless --fixed-fps 60 --path . -s addons/gut/gut_cmdln.gd -gdir=res://test/integration -gselect=<name> -gexit`.
  Die VOLLE Suite genau EINMAL am Schluß
  (`... -gconfig=res://.gutconfig.json -gexit`), zweiter Vollpass nur nach echtem Fehlschlag.
  Danach das Log nach `Ignoring|Parse Error|SCRIPT ERROR` durchsuchen — GUT überspringt kaputte
  Skripte still.
- `--import` genau einmal nach Anlegen/Umbenennen/Löschen globaler Klassen.
- Tests parsen `scene_root.gd` nie: nach Änderungen dort headless booten (`--quit-after 200`)
  und das Log auf Fehler prüfen.
- Bilder nur nach `E:/Generated Images/Fumble/<Lauf>/`, nie ins Repo.
- Kommentare: kurze deutsche Einzeiler, nur wo eine Regel nicht offensichtlich ist.
- Nicht committen, nicht pushen. Der Arbeitsbaum trägt bereits die unversionierte
  Stempel-Welle — nichts zurücksetzen, kein `git checkout`/`stash`/`reset`.
- Am Ende: `git diff -U0 | grep -c $'^+[^\t].*[^\t ]\t\t'` muß 0 sein (zerdrückte Escapes).

## 7. Stand und Offenes (2026-12-09)

Umgesetzt: `DieNet` (data/), `DieBloom` (dice/), `PressBenchBody` (table/), `PressBenchView` meldet
Bett, Sockel, Schild und `bay_state`, die Hub-Block-Ansicht ist samt Tests und
`tools/godot_auslage_probe.gd` abgebaut. Flug Pool ⇄ Bucht im Trage-Bogen, Aufklappen 0,6 s,
EIN Zustand `_bench_blooms`, EIN Abgleich `_sync_bench_dice`, EIN harter Weg
`_bench_dice_home_hard`. Gemessen (1280 × 720): Bank 946,0 × 551,2 Display-px, Zelle 72 Display-px
= 43,8 Bildschirm-px an der Werkstatt-Weitsicht, 28,0 in der Übersicht. Probe
`tools/godot_die_unfold_game_probe.gd` → `E:/Generated Images/Fumble/wuerfel_abwicklung_spiel_2026-12-09/`.

Offen:
- Parallaxe: die Platten liegen `BED_TOP` + Plattendicke über dem Tisch, der Klick mißt auf der
  Tischebene (an der Weitsicht ~5 Bildschirm-px Versatz zum Zellrand).
- Die Ziffern der Platten stehen in der Würfelschrift ohne Material-Kennfarbe des 2D-Netzes;
  Material und Rune liest man an der Platte selbst.
- Die Walze, die Matrix und PRÄGEN bleiben gemalt (Abschnitt 5).
