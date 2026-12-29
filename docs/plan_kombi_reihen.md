# Kombinations-Reihen und Modul-Stufen (Plan, 2026-12-22)

Status: gebaut 2026-12-26 (Regeln, Reihen, Bedienung, Umgebung); Balance ungespielt. Abweichung: die Module sind in Code gebaut (`ComboPartBody`), nicht in Blender. Alle Zahlen sind geschätzt und ungemessen, außer wo „gerechnet“ steht. Am 2026-12-27 ist die Brücke gestrichen (Nutzer): eine Wertung zündet nur noch die Module ihrer eigenen Reihe. Am selben Tag bekam der Modul-Körper seinen Stil (Nutzer, aus fünf Entwürfen): Chip-Gehäuse mit Beinchen, Form und Zeichen als Neonröhren. Am 2026-12-29 ersetzt `plan_modul_reihen_staerke.md` die Stufen-Werte (bis V), die Stufenform und gibt den Reihen einen festen Zuschlag; die Reihenklemme zahlt nur noch Mult.

## Ziel
- Zwei gleiche Module derselben Stufe VERSCHMELZEN zu einem der nächsten Stufe (I bis III). Doppelte sind damit nie wertlos.
- Die zwölf Kombinationen teilen sich ihre Steckplätze in vier REIHEN nach Seltenheit. Je seltener die Reihe, desto
  mehr Plätze: der Anreiz, für seltene Kombinationen zu graben und Neuwürfe zu wagen.

## Warum so
- Heute sind es 36 Plätze, von denen nur die der gespielten Kombination zählen. Verschmelzen spart Platz, und Platz ist
  bei 36 Fächern nichts wert.
- Familien nach Ähnlichkeit (Paare, Pasch, Häuser, Straßen) sind verworfen: Straßen lägen beim ersten Wurf in 9 % der Fälle,
  Paare in 98 % (gerechnet, frische Würfel).
- Die Reihen gibt es im Bild schon: es sind die Dreiergruppen von `DiceScoring.HAND_PRIORITY`.

## A. Entschieden (vom Nutzer)

### Die vier Reihen
| Reihe | Kombinationen (oben nach unten) | Plätze | 1. Wurf | nach 1 Neuwurf | nach 2 |
|---|---|---|---|---|---|
| 4 | Sechserpasch, Fünferpasch, Große Straße | 5 | 2 % | 12 % | 25 % |
| 3 | Viererpasch mit Paar, Doppelter Dreierpasch, Drei Zweierpäsche | 4 | 6 % | 23 % | 42 % |
| 2 | Viererpasch, Full House, Kleine Straße | 3 | 31 % | 70 % | 88 % |
| 1 | Dreierpasch, Zwei Paare, Paar | 2 | 98 % | 100 % | 100 % |

Gerechnet mit frischen Würfeln: die Reihe liegt irgendwie im Wurf; Neuwürfe gezielt auf sie, ohne Fumble-Regel.
- Alle Module einer Reihe wirken bei JEDER ihrer drei Kombinationen.
- Grundpunkte, Mult und Wachstum (Rampenlicht, Shader) bleiben je Kombination.

### Stufen und Verschmelzen
- Gleiche id UND gleiche Stufe, höchstens III. Stufe III braucht also vier Module der Stufe I.
- Laden, Topf und Wetten liefern nur Stufe I; eine höhere Stufe hat der Spieler immer selbst gebaut.
- Schwarzmarkt-Module haben keine Stufen.

### Aussehen
- Vier gleich lange Reihen am heutigen Platz der Chips. Links die drei Kombinationen untereinander, daneben die Plätze,
  rechts schließt eine Blende mit Lüftungsschlitzen und Schrauben die Reihe ab. Die Plätze beginnen in jeder Reihe an
  derselben Kante, die Zahlen stehen in einer Spalte.
- Neue quadratische Module; die Form auf dem Deckel nennt die Stufe wie bei den Materialien: Quadrat, Achteck, Kreis.
- Bilder und Prototyp: `E:/Generated Images/Fumble/kombi_reihen_2026-12-22/` (`D_blende_*.png`, `prototyp.gd.txt`).

## B. Einzelheiten (vom Nutzer bestätigt 2026-12-22)

### B1. Laden-Module: zehn statt vierzehn
Es fallen Widerstand, Kondensator, Spule (Zahlen ohne Bezug zu den Würfeln) und Sperrdiode (ohne sinnvolle Stufe).
Zahlen-Module zählen je Kombinationswürfel, damit größere Kombinationen auf jeder Stufe mehr davon haben.

| Modul | Seltenheit | I | II | III |
|---|---|---|---|---|
| Vorwiderstand | gewöhnlich | +4 Punkte je Kombinationswürfel und Auslösung | +10 | +20 |
| Lötpunkt | gewöhnlich (bisher selten) | +1 Mult je Kombinationswürfel und Auslösung | +2,5 | +5 |
| Münzprüfer | gewöhnlich | +$2 je Wertung | +$5 | +$10 |
| Anlasser | gewöhnlich | erste Hand der Runde: +2 Mult je Kombinationswürfel (bisher +6 fest) | +5 | +10 |
| Relais | selten | erster Würfel +1 Auslösung | +2 | +3 |
| Endstufe | selten | letzter Würfel +1 Auslösung | +2 | +3 |
| Reihenklemme | selten | +5 Punkte, +2 Mult je Modul der Reihe | +12, +5 | +25, +10 |
| Stromabnehmer | selten | +1 ⚡ je Wertung | +2 | +3 |
| Zählwerk | episch | wächst um +1 Mult je Wertung | +2 | +4 |
| Nebenschluss | episch | Würfel außerhalb der Kombination werden gewertet | und lösen +1× aus | und lösen +2× aus |

- Das Zählwerk ADDIERT beim Verschmelzen beide Stände; der Grundwert +1 bleibt.
- Reihenklemme, Acetylen und Schneidbrenner zählen KÖRPER, nicht Stufen: viele kleine gegen wenige große Module.
- Lötpunkt wird gewöhnlich, weil sonst nur drei gewöhnliche Module übrig sind und jedes gewöhnliche Paket dieselben drei zeigt.

Gerechnet, Anteil der Laden-Pakete (Ladenstufe 1), die ein bestimmtes Modul zeigen:
| | heute | neu |
|---|---|---|
| gewöhnlich | 28 % | 42 % |
| selten | 19 % | 28 % |
| episch | 10 % | 10 % |

Wer ein gewöhnliches Modul verfolgt und 15 Pakete öffnet, sieht es in rund neun von zehn Läufen viermal: Stufe III ist dort
der Normalfall, bei epischen die Ausnahme. Hebel, falls zu leicht: weniger gewöhnliche Pakete oder flachere Werte in Stufe III.

### B2. Schwarzmarkt-Module: sieben statt acht, ohne Stufe
- Verstärkerröhre, Hochspannungsröhre, Parallelschaltung, Schwingkreis, Nachbrenner bleiben. „Diese Kombination“ heißt überall „diese Reihe“.
- Quer- und Längsbrücke werden EINE Brücke (`BRIDGE`): sie zündet auch die Module der Reihe DARUNTER, genau eine Reihe tief,
  ohne Kette. Anders als heute bringt sie keinen Grundwert einer zweiten Kombination. In Reihe 1 wirkt sie nicht, das sagt der Einbau vorher.
- Kopplung: jedes andere Modul der Reihe zählt einmal mehr. In Reihe 4 verdoppelt sie vier Module samt Stufe III, darum wirkt
  höchstens EINE je Reihe.

### B3. Einbau, Tausch, volles Brett
Vierzehn Plätze sind bald voll, darum zählt ein möglicher Verschmelzungs-Partner als Platz.
- Ein Modul auf seinem Zwilling (gleiche id und Stufe) verschmilzt, beim Einbau wie beim Umstecken, auch zwischen Reihen. Das Ergebnis liegt am ZIEL.
- Auf ein anderes Modul: Umstecken tauscht, ein Paket-Modul vernichtet das verdrängte, wie heute.
- Zeitfenster wie heute: belegte Plätze nehmen nur im Bearbeitungs-Fenster, auch zum Verschmelzen.
- `can_place(part)`: freier Platz ODER Zwilling. Er ersetzt `parts_room()` bei Schwarzmarkt und Topf.
- Schwarzmarkt bei vollem Brett: Kauf erlaubt, solange das Bearbeitungs-Fenster offen ist; das verdrängte Modul ist verloren.
  Sonst „STECKPLÄTZE VOLL“. Ohne diese Regel wäre der Schwarzmarkt für Module mit vollem Brett tot.
- Topf-Modul ohne Platz und Zwilling: zahlt seinen Ladenpreis, wie heute.

### B4. Boss-Konditionen
- Drosseln gelten weiter je Kombination: ihre Zeile zeigt AUS, die Module der Reihe wirken bei den anderen beiden weiter.
- Mit der Sperrdiode fallen `_chip_guarded` und `_release_guarded`. Tot und mit zu löschen: `ComboPart.weight_bonus`, `overtime`
  (niemand setzt sie mehr).

## C. Umsetzung

### Welle 1: Kern (`data/`, `core/`)
- `ComboRows` (neu, `core/`, rein): `ROWS := 4`, `SLOTS_PER_ROW := 5` (seit 2026-12-29, vorher 5, 4, 3, 2 je Seltenheit), `row_of(key)` = Index in `HAND_PRIORITY` / 3, `keys_of(row)`.
- `ComboPart`: `level`, `MAX_LEVEL := 3`, `has_levels()`, `merges_with(other)`, `merged(other)`; Texte aus der Stufe statt fest.
  `CLUSTER_COLUMNS` und die Nachbar-Suche (`right_of`, `below_of`) fallen.
- `ComboPartEffects`: Werte je Stufe als Tabellen. `chip(combo_parts, key)` löst auf die Reihe auf, dann bleiben die Aufrufer
  der Wertung gleich. `chain_keys` wird zu `chain_rows`. `firing_mult` wird `float` (2,5).
- `GameRun`: `combo_parts` nach Reihe; `parts_of(row)`, `socket_count(row)`, `install_pending_part_at`, `move_part`, `merge_target`,
  `can_place`. Verschmelzen bucht atomar VOR dem Licht. `book_combo_scored` und `book_part_energy` laufen über `chain_rows`.
- Die drei Spiegel der Wertung ändern sich gemeinsam: `DiceScoring._base_and_mult`, `ScoreBreakdown.build`, `MaterialEffects`.
- `RoundLog` und `ComboPart.copy_layout`: Belegung nach Reihe, sonst zeigt der Rückblick falsche Module.
- `PotPrize.room_of`: Platz nach `can_place`, bereits gegriffene Zwillinge zählen als belegt. Wetten und Topf liefern Stufe I.
- `tools/sim/`: Bots an die Reihen anpassen, NICHT laufen lassen.

### Welle 2: Körper (`table/`)
- `ComboRowView` ersetzt `ComboChipView`: Gehäuse, Anzeige mit drei Zeilen, Plätze, Blende. EIN Schreiber `set_sockets`.
  Je ZEILE bleiben: Gold der liegenden Kombination, Rampenlicht, AUS, Ansage-Plakette, Klick. Je PLATZ: Hover, Einbau-Ruf, Blitz.
- `ComboPartBody`: neue Hülle, etwa 2,0 × 2,9 × 1,3 (heute 2,3 × 0,82 × 1,68); Stufenform mit Terrassen, eigenes Zeichen je Modul,
  Wert als Schrift, LED der Seltenheit. Modelle aus `tools/blender_pin_models.py`.
- `TableScreen`: Zellen, `place_combo_cluster`, Adern und Kometen-Pfade (`wiring_paths_to_cell`) nach Reihe. Das Feld bleibt 26,4 × 15,2 groß.

### Welle 3: Bedienung (`scene_root`, `ui/`)
- Einbau, Umstecken und Verschmelzen: Zwillinge leuchten grün, sobald ein Modul in der Hand oder gewählt ist; die Auskunft auf
  dem Grubenschirm nennt das Ergebnis („Lötpunkt II: +2,5 Mult“).
- Zeremonie: das getragene Modul sinkt in seinen Zwilling, ein Blitz, die Form wechselt. Endzustand zuerst, ein Klick springt ans Ende.
- Wertung: Blitz am Platz, die Brücke pulst in die Reihe darunter.
- Lexikon: Reihe, Verschmelzen, Modul-Stufen; gestrichene Module raus.

### Welle 4: Umfeld der größeren Module
EINE Größe je Ding: das neue Modul belegt rund die dreifache Fläche. Prüfen und anpassen: Modul-Paket samt Öffnung über der Grube,
Beute-Kanal und Wett-Fassung (`PotLootBody`, `BetSocketBody`), Schwarzmarkt-Fach (`SecretShopBody`), Bibliothek links (`TableBankView`).
**Das ist im Prototyp nicht geprüft** und das größte Risiko fürs Aussehen; darum zuerst mit Kisten in Zielgröße, dann erst die Modelle.

### Abschluß
- Tests: `test_combo_parts`, `test_combo_parts_wave2`, `test_combo_sockets`, `test_combo_chip_view`, `test_combos_scene`,
  `test_combo_part_models` umschreiben; neu: Verschmelzen (Stände, Stufe III, Zwilling bei vollem Brett), Brücke ohne Kette, Reihen-Zuordnung.
- Einmal am Ende die volle Suite, Log auf `Ignoring|Parse Error`, dann ein kopfloser Boot.
- Umschreiben: CLAUDE.md in Wurzel, `core/`, `data/`, `table/`, `ui/`.

## D. Sichtprobe des Prototyps (1280 × 720)
- Namen an der Station rund 29 px, in der Übersicht rund 8 px: dort erkennt man Reihe und Farbe, liest aber nicht.
- Alle zwölf Namen passen ungeschrumpft neben die Zahlen. Würfel-Symbole haben neben langen Namen keinen Platz und entfallen.
- Platzhalter waren: Zeichen auf den Modulen, Seltenheits-LED, Hover und Ansage-Plakette.

## E. Offen
1. **Balance.** Seltene Reihen bekommen höhere Grundwerte, mehr Plätze und mehr Würfel. Blind-Wachstum und Stufen-Werte sind
   ungemessen; der Simulator läuft erst auf Ansage.
2. **Acetylen und Schneidbrenner** zählen in Reihe 4 mit Brücke bis zu neun Module statt drei. Ihre Werte (+10 Basis, +3 Mult je Modul)
   gehören vermutlich gesenkt.
3. **Reihenklemme III** in voller Reihe 4 bringt +125 Punkte und +50 Mult; der erste Kandidat zum Kürzen.
4. **Lesart der Blende:** wird sie für gesperrte Plätze gehalten, hilft nur ein ruhigeres Gehäuse, kein Hinweistext.
