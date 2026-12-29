# Plan: Das Lexikon als versenktes Band

Stand 2026-12-29: alle vier Schritte GEBAUT (dazu Verweise an Theke und Grube, offene Enden unter der Tischkante). Ersetzt das Banktablett links am Tisch (`TableBankView`) UND das Lexikon im Hub (`LexikonView`).

**[E]** vom Spieler entschieden · **[V]** Vorschlag, offen für Einspruch · **[U]** geschätzt, ungemessen.

Bilder: `E:/Generated Images/Fumble/lexikon_grube_2026-12-29/` (`Entwurf_A/B/C.png`; gebaut wird die Mischung aus allen dreien).

## 1. Was der Spieler sieht

- **[E]** Links am Tisch ist eine GRUBE in die Platte versenkt. Darin läuft ein Band mit allem, was es im Spiel gibt, als echte Körper, dazu
  die Grundbegriffe. Aller Text steht auf dem Boden des Bandes, einen Info-Schirm gibt es nicht.
- **[E]** Das alte Lexikon im Hub entfällt ganz. Der Knopf im Hub bleibt und fährt hierher.
- **[E]** Alles ist von Anfang an sichtbar, auch Schwarzmarkt-Ware.
- **[E]** Die Kamera steht so nah wie heute an der Bank. Die Grube ist darum kürzer als das alte Tablett: 24,6 × 33 Einheiten samt Leiste
  statt 60 lang. **[V]** Sie liegt am Spieler-Ende des Bands, wo die Station heute hinsieht; darüber bleibt freie Platte.

### Zwei Arten von Zeilen
- **[E]** **CHARMS liegen im Raster**, drei Disketten nebeneinander, darunter nur der Name: die Wirkung steht schon auf der Diskette. Ein Klick
  öffnet unter ihrer Reihe das FACH mit Name, Seltenheit, Wirkung und Verweisen; das Band darunter rückt nach. Ein zweiter Klick oder ein
  anderer Charm schließt es. Es ist immer höchstens ein Fach offen.
- **[E]** **Alles übrige steht in Zeilen**: links der Körper, rechts Name, Seltenheit und der ganze Text mit Verweisen. Die Höhe folgt dem Text.

### Kapitel in Reihenfolge des Bandes
| Kapitel | Einträge heute | Körper links in der Zeile |
|---|---|---|
| Begriffe | 40, dazu neu „Geld“ | Schild mit Zeichen in der Farbe der Wertungsart; Geld: die sieben Chips |
| Charms | 120 (32 / 36 / 38 / 2 / 12 nach Seltenheit) | Diskette, im Raster |
| Essenzen | 39, davon 5 geheim | Würfel mit der Essenz |
| Materialien | 7 | Würfel, dessen Seiten das Material in Stufe I, II und III zeigen |
| Stempel | **0, neu zu schreiben** | Riegel |
| Module | 16 | Modul in Stufe I |
| Pakete | **0, neu zu schreiben** | Paket, je Sorte eines |
| Boss-Regeln | 13 | Schild mit `RuleGlyph` |

- Das Kapitel „Gravuren“ ist heute leer (alle Einträge sind Alias auf Material oder Pointer) und entfällt.
- **[V]** Stempel: je WIRKUNG eine Zeile (Normal, Breit, Hoch, die Materialien als eine, jede Sonder-Sorte), dazu eine Zeile FORMEN mit den gemalten
  Formen je Seltenheit. Eine Zeile je Form wären rund 50 ohne eigenen Text.
- **[V]** Begriffe stehen nach Thema statt alphabetisch (Wertung, Etappe und Balken, Würfel und Prägen, Laden), die übrigen Kapitel nach Seltenheit,
  darin nach Name. Geparktes (Wetten, Expansions) fehlt wie bisher.

### Leiste und Tasten
- **[E]** Links neben der Grube die LEISTE: je Kapitel ein Stück, so lang wie sein Anteil am Band, mit Mindesthöhe für die Schrift. Ein Rahmen
  zeigt, wo das Band steht; das laufende Kapitel ist gold. Unter „Charms“ stehen die fünf Seltenheiten in ihrer Farbe.
- **[E]** Klick auf ein Kapitel oder eine Seltenheit fährt das Band dorthin. **[V]** Ziehen auf der Leiste schiebt es wie ein Rollbalken.
- **[E]** Oben links zwei Tasten ZURÜCK und VOR wie im Browser. Ohne Ziel sind sie dunkel.

## 2. Bedienung

| Eingabe | Wirkung |
|---|---|
| Ziehen in der Grube | **[E]** Band folgt der Hand, läuft mit Schwung aus und rastet sanft auf eine Zeile |
| Mausrad | **[E]** eine Zeile weiter |
| Klick auf ein Verweis-Wort | **[E]** Band fährt zu diesem Eintrag, sein Rand blitzt kurz |
| Klick auf eine Diskette | Fach auf oder zu |
| Hover | Körper hebt sich leicht, Verweis-Wort hellt auf |
| Rechtsklick | **[E]** verläßt den Bereich, dorthin, woher der Spieler kam |

- **Klick oder Ziehen** entscheidet der Weg: unter 6 Bildschirm-px **[U]** ist es ein Klick, gewertet beim Loslassen.
- **Verlauf**: jeder SPRUNG (Verweis, Kapitel, Aufruf von außen) legt Stand und offenes Fach ab. Ziehen und Rad legen nichts ab. Ein neuer
  Sprung nach ZURÜCK löscht das VOR. Ein neuer Lauf leert den Verlauf, das Band steht wieder am Anfang.
- **Weite Sprünge** fahren nicht das ganze Band ab: das Band setzt eine Grubenlänge vor dem Ziel neu an und fährt den Rest in höchstens 0,6 s **[U]**.
- **Nur an der eigenen Station** nimmt die Grube Klicks, Ziehen und Rad an; von fern ist der Klick der Flug dorthin, wie bei Theke und Werkstatt.
- **[V]** Aus dem Laden führt ein Klick auf die Grube oder der Hub-Knopf hierher und der Rechtsklick zurück an die Theke. Das ist eine Ausnahme von „den
  Laden verläßt nur FERTIG“, denn die Etappe beginnt dabei nicht. Dieselbe Rückkehr gilt für jede Station (`lexikon_prev_mode`).
- **[V]** Während der Wahl des Balkens darf nachgeschlagen werden, die Wahl bleibt offen. Reist das Licht, überspringt ein Klick es wie überall.
- Modale Zustände (Titel, Paket-Öffnung, Modul-Einbau, Beute, Charm-Tausch) sperren die Grube.
- **[E]** Was der Spieler besitzt, trägt ein kleines Licht am Rand seiner Zeile oder unter seinem Namen: Charms, Module (Lager und Reihen) sowie
  Essenzen auf eigenen Würfeln.

## 3. Bau

### Neue Teile
| Datei | Aufgabe |
|---|---|
| `scripts/ui/lexikon_band.gd` (`LexikonBand`, static) | Reine Ordnung: aus `Lexikon`, offenem Fach und gemessenen Texthöhen die Zeilen `{id, kind, chapter, v, h}`. Fragen: Zeile bei v, v einer id, Kapitel bei v, Länge je Kapitel |
| `scripts/ui/lexikon_band_view.gd` (`LexikonBandView`) | Malt den sichtbaren Ausschnitt in einen SubViewport, meldet Rechtecke für Körper und das Wort unter einem Punkt |
| `scripts/ui/lexikon_rail_view.gd` (`LexikonRailView`) | Malt Leiste und Tasten, meldet ihre Trefferflächen |
| `scripts/table/lexikon_pit_view.gd` (`LexikonPitView`) | Wanne, Rahmen, Bandkörper; stellt die Körper auf die gemeldeten Rechtecke; Ziehen, Schwung, Sprung, Verlauf |

- `seat(state, hard)` ist der EINE Schreiber der Grube (`state` = Stand des Bandes, offenes Fach), `settle_hard` der harte Weg.
- `Lexikon` bekommt die Kategorien Stempel und Pakete, den Begriff Geld und die Reihenfolge der Begriffe. `entry`, `spans` und `linkify` bleiben.

### Das Loch
Das Band liegt halb neben der Anzeige (Anzeige ab z = −62,4, Grube ab etwa −67). Es braucht darum ZWEI Ausschnitte, im Entwurf erprobt:
1. `TableScreen`: neuer Dauer-Platz `PIT_LEXIKON := 10` (frei) in `PERMANENT_PITS`, Rechteck aus `LexikonPitView.pit_rect()`.
2. `TableBodyView._build_deck`: dasselbe Rechteck aus dem Deck-Ring schneiden. Es liegt dort an der Kante der Anzeige, sonst scheitert das
   Dreiecksnetz an einem Loch im Inneren.

Tiefe 2,7. Körper unter der Kante verschwinden von selbst unter Platte und Rahmen, ein eigener Schnitt ist nicht nötig. Der höchste
liegende Körper ist der Würfel mit rund 1,9 (Pakete höchstens 1,06), die Tiefe reicht also.

### Text
- EIN SubViewport von Grubengröße plus einer Zeile Überhang, 48 px je Einheit **[U]**. Er malt nur, während das Band läuft oder sich etwas ändert.
- Text setzt `LexikonText` (Verweis-Wörter sind einzelne Labels), kein `RichTextLabel`. Er wird hier zum ersten Mal eingebaut.
- Der Zeigerstrahl trifft den versenkten Boden (y = −2,7), nicht y = 0. Daraus folgt der Punkt im SubViewport, `keyword_at` nennt den Verweis.
  Mausereignisse werden nicht weitergereicht. Die Grube fragt VOR `_forward_screen_mouse`, weil rechts die Anzeige darunter läge.
- Lesbar bei 1280 × 720: Fließtext mindestens 10 Bildschirm-px an der Station.

### Körper
- Es stehen nur die Körper der sichtbaren Zeilen und je einer davor und danach, das sind höchstens etwa 15 **[U]**. Alle hängen an EINEM Knoten, der fährt.
- Je Bild wird höchstens EIN neuer Körper gebaut; wer herausfährt, geht in einen kleinen Vorrat je Art. Die Schrift ist beim schnellen Ziehen
  sofort da, der Körper kommt nach.
- Größen wie überall (`DIE_SCALE`, `CharmDiskView.SIZE`, `HULL`, `StampStick`), kein eigener Maßstab.
- **Offen, kein Teil dieses Plans:** acht Charms haben kein 3D-Modell, ihr Bild bleibt leer (Zylinderhut, Straßenmusiker, Trinkgeldglas, Rücklicht,
  Stroboskop, Galgenfrist, Schwarze Katze, Aschewolke). In der Sammlung fällt das mehr auf als im Laden.

### Bewegungs-Gesetz
Das Band ist eine neue Bewegung: der Spieler schiebt Ausgestelltes in der Grube. Es wird in der `CLAUDE.md` als Ausnahme benannt.

### Was fällt
- `TableBankView` samt `test_table_bank_view` und `godot_table_bank_probe`. `DieCardView.soul_only` hat nur dort einen Nutzer und fällt mit;
  `godot_kombi_reihen_probe` nennt die Bank und wird angepaßt.
- `LexikonView` samt `test_lexikon_view`, die Hub-Seite, `_forward_lexikon_wheel`, der Lexikon-Zweig im Rechtsklick und in `_hub_page_blocked`.
- `open_lexikon(id)` bleibt der EINE Eingang und ruft künftig die Grube. `CameraRig.Mode.BANK` bleibt als Station, die Rahmung kommt aus der neuen Grube.
- **[V]** Die `CharmLibraryView` (alle Charms mit drehbarem Modell und Schenk-Knopf, ein Testwerkzeug) bleibt vorerst.

## 4. Wellen

Jede endet spielbar.

1. **Inhalt und Ordnung.** `Lexikon` ergänzen, `LexikonBand`. Tests: jede id genau einmal auf dem Band, Kapitel lückenlos, das Fach verschiebt nur, was
   darunter liegt, Geparktes fehlt.
2. **Grube und Bild.** Beide Ausschnitte, Wanne, Bodentext, Körper mit Vorrat, Leiste. Das alte Tablett geht. Tests: nie mehr Körper als erlaubt,
   Körper liegen auf ihren gemeldeten Rechtecken, das Loch bleibt nach `clear_lift_pits` offen. Sichtprobe an der Station und aus der Übersicht, dazu
   Zeichenaufrufe und Bildrate gegen das alte Tablett.
3. **Bedienung.** Ziehen, Rad, Rasten, Fach, Verweise, Verlauf, Rückkehr, Besitz-Lichter. Tests: Klick gegen Ziehen, Verlauf vor und zurück,
   Rückkehr zur Herkunft, Laden bleibt offen, Sperre in modalen Zuständen.
4. **Umzug.** Hub-Seite und altes Lexikon löschen, `CLAUDE.md` (Wurzel, `table/`, `ui/`) umschreiben. Volle Suite einmal, headless booten.
5. **[E] Später:** Verweis-Wörter in Laden und Grube anklickbar machen, sie führen über `open_lexikon(id)` hierher.

## 5. Risiken
- **Länge.** Das Band ist grob 30 Grubenlängen lang **[U]**. Leiste und Verweise tragen die Navigation, das Ziehen nur das Stöbern.
- **Ruckeln** beim ersten Durchfahren der Charms: ihre Bilder kommen aus 3D-Modellen und werden erst beim ersten Zeigen gerendert. In Welle 2 messen;
  notfalls lädt das Kapitel beim Anflug der Station vor.
- **Kleine Körper.** Module sind mit 2 × 2,9 Einheiten klein an dieser Station. Der Text trägt die Zeile, ihr Maßstab bleibt.
