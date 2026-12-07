# Plan: Die WALZE als LACK-ROTOR mit LESEKOPF-LEISTE (2026-12-04)

Spieler-Wahl aus `tools/blender_drum_variants.py` (Bilder `E:/Generated Images/Fumble/walze_varianten_2026-12-04/`):
**Körper von A · LACK-ROTOR, Leser von C · PORTAL-LESEKOPF** — aber die Leseköpfe sind in Ruhe
UNSICHTBAR: sie wohnen in der LEISTE über der Walze und tauchen NUR während des Prägens auf.

## Was gilt nach der Welle

### Der Körper (`DrumView`, table/)
- Jede Scheibe ist EIN Vierkant aus Klavierlack (tiefschwarz, Klarlack-Glanz, runde Längskanten,
  Fase ~0,2 Welt bei Kante 3,88), auf ALLEN vier Seiten dieselbe flache Mulde (dunkler Grund) mit
  einer dünnen ROSÉGOLD-Einlage rings um die Mulde (Rolle wie `Rose` der Kassette).
- Die SORTE sagt allein eine LICHTKANTE in der Sortenfarbe: ein schmaler Strich an der
  VORDEREN Oberkante der belegten Seite (Bild-unten, von oben sichtbar — nicht von der Karte
  verdeckt). Belegt hell, die drei anderen Seiten tragen ihre Lichtkante sehr schwach (0,1).
  Stromlos (`set_powered(false)`) dimmen Lichtkanten wie bisher die Lampen.
- **Gestorben**: die Mulden-Motive je Sorte auf den Seiten (`ShelfStackView.build_bay`,
  `MagazinTrayDress.build_holder` auf der Walze — Lochraster, Studiospule, Korb, ESD-Matte),
  `_build_bed`/`_well_frame`/`_prints`, die vier Leser auf den Seiten (Fühlhebel, Klappe,
  Rollsiegel, Brenner: `_build_feelers`, `_build_lid`, `_build_roller`, `_build_burner`,
  `FEELER_*`, `LID_*`, `ROLLER_R`, `BURNER_ARM`, `SWEEP_TIME`) samt ihren Stellungen
  `POSE_READY`/`POSE_LOADED` auf der Scheibe. Die Karte liegt `PROUD`-artig in der Mulde wie
  bisher über `card_sink`/`seat_point` (Karten-Maße und Lage ändern sich NICHT).
- **LEER liegt die Mulde OBEN** (Spieler-Wunsch): `EMPTY_ANGLE` wird 0 — keine Scheibe steht mehr
  auf Kante. Die leere Seite oben trägt einen leicht cyanfarbenen Grund und eine cyan
  Lichtkante (schwach). Freies Drehen einer leeren Scheibe (`spin_by`/`spin_drag`/`spin_release`)
  bleibt, rastet auf ganzen Vierteln.
- Zwischen den Scheiben je eine dünne STAHL-DISTANZSCHEIBE (Radius ≈ 0,53 × Kante, so dick wie
  die Lücke `pitch × (1 − SLICE_SHARE)` hergibt) mit einem feinen cyan Saum; an beiden Enden der
  Walze die blanke ACHSE in einem LAGER (Stahlring; einen Lagerbock nur, wenn der Graben an den
  Stirnseiten Platz hat — das Layout wird dafür NICHT geändert).
- Die HAUBE gesperrter Scheiben bleibt (Shader, Preis, Gleiten), sie paßt nur auf den neuen Körper.

### Die LESEKOPF-LEISTE (neu, table/, z. B. `DrumReaderBar`)
- Eine Stahlleiste über der ganzen Walze im Band der NUMMERN über dem Graben (`drum_layout`:
  `SLICE_NUMBER_UNITS`/`SLICE_NUMBER_GAP`), flach (Oberkante ≤ ~0,15 über dem Tisch), matter Stahl.
  Darauf je Scheibe die gravierte NUMMER (dunkel) und ein kleines LICHTFENSTER: belegt in der
  Sortenfarbe, leer schwach cyan, gesperrt schwach bernstein. Die 2D-Nummern (`SliceNumber%d`) sind
  dann tot; der Preis der nächsten gesperrten Scheibe steht ohnehin auf ihrer Haube. Klick-Flächen
  (`slice_rect`, `_build_unlock`) bleiben, wie sie sind.
- In der Leiste je Scheibe ein LESEKOPF (in Ruhe ganz unter der Leiste versenkt, unsichtbar):
  ein Lack-Kopf an einem Stahlarm mit einer LED-Linie in der Sortenfarbe der gelesenen Karte.
- **Ablauf beim Prägen** (gehängt an die bestehenden Takte in `scene_root`, `#region DIE ÜBERTRAGUNG`):
  1. `_on_chamber_opening` (Vor-Takt): die Köpfe ALLER belegten Scheiben steigen aus der Leiste
     (aufrecht stehende Klingen, LED schwach in der Sortenfarbe).
  2. `_lock_slices` (je Scheibe beim Verriegeln, statt bzw. neben `drum.flash(i)`): der Kopf dieser
     Scheibe klappt um sein Scharnier an der Leiste flach auf die Karte, LED hell.
  3. `_on_stream_passed(index)`: der Kopf LIEST (LED-Blitz, ein kurzer Abtast-Schwenk), danach hebt
     er sich wieder in die aufrechte Lage, während die Karte ausbrennt.
  4. `_on_stream_struck` bzw. `_on_chamber_closing`: alle Köpfe versinken in die Leiste.
  Leere Scheiben haben keinen Kopf im Lauf. Beim Verdichten gibt es keinen Lauf mehr (Labor).
- Regeln: Endzustand zuerst (der Zustand ist ein Wert je Kopf — VERSENKT / AUF / GELESEN — und
  die Fahrt nur der Weg), EIN Schreiber je Kopf, EIN harter Aufräum-Pfad (alle versenkt), gerufen
  von jedem bestehenden harten Weg der Übertragung (`_settle_transfer`, `_reset_bench_migration_hard`,
  Laufwechsel, `_drop_cables`-Nachbarn). `skip_ceremony` bzw. ein Abbruch läßt nie einen Kopf stehen.
- Der Kopf darf die Karte nicht ganz verdecken (die verbrennende Karte muß lesbar bleiben):
  flach liegt er auf dem hinteren Drittel der Karte, ~1,1 breit.

### Graben
- Die cyan Tick-Striche am Grabenrand und die teal Lichtleisten-Wandhaut des Walzen-Grabens
  weichen einer Stahlfase am Rand und EINER durchgehenden cyan Lichtlinie knapp unter der Kante
  (`drum_pit`, `PackPitView`); andere Gruben bleiben unverändert. Wo die Ticks gemalt werden,
  bitte im Code suchen (WorkshopView oder TableScreen).

## Nicht-Ziele
- Kein Layout-Umbau (Maße von Graben, Scheibe, Karte, Nummern-Band bleiben; gemessene Zahlen in
  den CLAUDE.md-Dateien bleiben gültig).
- Keine Änderung an GameRun, Serie, Buchung oder den Takten von `WorkshopView`.

## Abnahme
- Tests: `test/integration/test_drum_view.gd` angepaßt (leer liegt oben; Lichtkanten; keine Leser
  auf den Seiten) plus ein neuer Test für die Leiste (Ruhe = alle versenkt und unsichtbar; Ablauf
  der Zustände; harter Weg versenkt alle; Endzustand zuerst).
- Sichtprobe im Spiel (Werkstatt-Weitsicht und Nahsicht; dazu ein Bild MITTEN im Prägen mit
  liegenden Köpfen) nach `E:/Generated Images/Fumble/walze_lack_rotor_spiel_2026-12-04/`.
- Doku: Absätze zur Walze in `CLAUDE.md` (Wurzel: *Die WERKSTATT liegt UNTER und NEBEN dem Pool*,
  *Scheiben freischalten*) und `scripts/table/CLAUDE.md` (*Die Data-Cells* / Walze) kurz nachführen,
  Gestorbenes als gestorben nennen. Kommentare: knappe deutsche Einzeiler.
