# Plan: Die Bündel als drei Haufen in der Grube (2026-12-19)

Ersetzt die Bündel-KARTEN auf dem Grubenboden (`PotBundleView`, `plan_topf_buendel.md`) durch echte Körper.
Die Buchung (`GameRun.take_pot`, `pot_offers`, `PotBundle`) bleibt in ihrem Kern; nur das Würfeln der Ware
und der Weg der Module ändern sich.

## Entscheidungen des Nutzers
1. **Drei gleich große Felder im Grubenschacht**, links → rechts: KASSE (Geld + Energie), WARE (Stempel +
   Module), HAUPTGEWINN (Seele). Die Felder liegen fest; fehlt ein Bündel (Topf zu klein), bleibt sein Feld leer.
2. In jedem Feld liegt der Inhalt PHYSISCH: Geld als Chips (wie im Chip-Tray), Energie als Akku-Zellen bzw.
   violette Körper, Stempel als `StampStick`, Module als ihre Grube-Körper (wie beim Modul-Paket), die Seele
   als Karte. Rest-Geld in Ware/Hauptgewinn liegt als kleiner Chip-Stapel im jeweiligen Haufen.
3. **Text im HUD darunter**: die Hub-Startseite (`RoundHeroView`, die Seite unter der Grube mit „Etappe ·
   Runde“) zeigt während der Wahl drei Spalten, je eine unter ihrem Haufen, mit Name und Inhalt als Zeilen in
   den Kennfarben (Inhalt der heutigen `PotBundleView.lines_of`/`item_line`). Hover über Haufen ODER Spalte
   hebt beide; ein Klick auf Haufen oder Spalte wählt, ohne Bestätigung.
4. **Gewählt**: der Haufen geht in den Besitz über die bestehenden Wege (Geld und Energie als Licht, Stempel
   im Trage-Bogen ins Lager, Seele wie heute). **Die anderen Haufen** fallen durch den Glasboden der Grube
   nach unten weg — derselbe Fall wie die Kristalle beim Fumble.
5. **Module aus dem Topf** bleiben nach der Wahl als Körper in der Grube liegen, genau wie nach dem Öffnen
   eines Modul-Pakets, und der Spieler steckt sie EINZELN. Anders als beim Paket werden ALLE behalten (kein
   1 aus 3, kein Verfall, kein Zurück-in-den-Beutel; es gibt keinen Beutel). Dafür würfelt das Bündel nie mehr
   Module, als freie Steckplätze da sind (`free_socket_count()` minus schon wartende); der Wert, der dafür
   übrig bleibt, geht an Stempel bzw. Geld. Damit verdrängt ein Topf-Modul nie ein altes.
6. **Modul-Beschreibung in der Grube**: die Auskunft zum gewählten/aktiven Modul (Name, `description`, Hinweis
   „Wohin mit …?“) steht auf dem Grubenschirm, nicht mehr im Einbau-Banner oben links über dem Kombi-Raster
   (`_show_install_banner` → `table_screen.show_install_banner`). Gilt für Modul-Pakete UND Topf-Module.
   Wett-Module (nicht aus Paket/Topf) dürfen beim Banner bleiben, falls sie nie über die Grube gehen.
7. **Zufall statt Kopien**: `PotBundle.best_part` nimmt heute nur die höchste bezahlbare Rarität → bei großem
   Topf fast nur die 2–3 Legendären, mehrfach. Neu: gewichteter Griff (`ComboPart.pick_weighted`, also nach
   `RARITY_WEIGHTS`) über ALLE bezahlbaren Laden-Module. Wiederholungen sind erlaubt, wenn der Zufall sie
   bringt; es gibt keine Sperre. Für Stempel genauso: Größe nicht immer die höchste, sondern gewichtet unter den
   bezahlbaren (Gewichte geschätzt, als ungemessen markieren). Der Hauptgewinn-Ersatz (keine Seele bezahlbar)
   darf weiter das teuerste Stück nehmen.

## Bauhinweise
- Endzustand zuerst / EIN Schreiber: die Haufen sind ein Körper je Feld (oder ein Körper `PotHeapsBody` mit
  `seat(state, hard)`), gebaut aus `run.pot_offers`; harter Weg in `_pot_ceremony_hard`. Ein Klick vor der
  Wahl springt zur stehenden Wahl (wie heute `_pot_skip`).
- Das Licht (`PotBlobBody` `MODE_SPLIT`) teilt sich in die drei FELDER (Ziele = Feldmitten), dort „wachsen“
  die Haufen aus dem Licht. Danach Wahl.
- Bewegungs-Gesetz in der Wurzel-CLAUDE.md (Abschnitt Topf) umschreiben: Haufen liegen als Körper in der
  Grube, nicht gewählte fallen durch das Glas, Topf-Module bleiben zum Stecken liegen.
- `take_pot` bucht Module künftig in einen Grube-Weg: entweder `from_pack = true` mit einem neuen Merkmal
  „alle behalten“ (z. B. `ComboPart.from_pot`, `install_loses_displaced` false, nicht verwerfbar, kein Verfall,
  zählt nicht in `module_keeps`), oder ein eigener Zweig. Die Grube-Reihe (`_pit_parts`, `_pit_part_bodies`)
  zeigt dann auch Topf-Module; ohne Beutel endet die Reihe, wenn sie leer ist.
- `PotBundleView` stirbt oder wird zur HUD-Spaltenanzeige umgebaut; ihre Tests mitziehen.
- Doku: `scripts/ui/CLAUDE.md` (Abschnitt Bündel), `scripts/table/CLAUDE.md` (Nehmen), Wurzel-CLAUDE.md
  (Topf, MODAL-Liste, Bewegungs-Gesetz) im selben Zug umschreiben, nicht anhängen.

## Offen
- Zahlen der Stempel-Größengewichte: geschätzt, ungemessen.
