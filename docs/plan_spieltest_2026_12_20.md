# Spieltest 2026-12-20: neun Änderungen

Rückmeldung aus einer langen Testsitzung. Drei Pakete, zwei Wellen: A und B laufen parallel
(getrennte Dateibereiche), C läuft danach allein, weil die Zahlen-Umstellung quer durch alles geht.

## Paket A — Werkstatt und Kamera-Fluss

**A1 Block frei wählen.** Der Tisch zieht keinen Block mehr. `GameRun` hält `bench_block: int`
(statt `bench_roll`), `bench_blocks()` liest ihn, `choose_bench_block(k) -> bool` setzt ihn.
- Gesperrt (false, nichts geändert), sobald in dieser Runde geprägt wurde (`presses_this_round > 0`)
  oder außerhalb des gültigen Bereichs; ein ausgesetzter Block (`sitting_out_block`) ist wählbar.
- Ein Wechsel verwirft den ungebuchten Plan auf dem Brett (der Plan gehört zum Block).
- `advance_round` setzt den Block NICHT neu (der Spieler behält seine Wahl); er wird nur geklemmt,
  falls `block_count()` schrumpft. Start: Block 0.
- Bedienung: an der Werkstatt-Station eine Block-Leiste (1–5) im Werkstatt-Fenster; der gewählte
  ist gold. Zusätzlich wählt ein Klick auf ein Nummernschild / einen Vorrats-Würfel seinen Block und
  fährt an die Werkstatt (heute fährt er nur hin).
- Die Bank zeigt Reihen: nach `swap_blocks` folgt die Wahl der REIHE, nicht dem Block (wie heute).
- CLAUDE.md: Satz „welcher Block auf der Bank liegt, wählt nie der Spieler“ und der Prägebank-Absatz
  werden umgeschrieben; `scripts/core/CLAUDE.md` Zeile zu `bench_roll` ebenso.

**A2 Laden → Werkstatt → Grube.**
- FERTIG an der Theke: wie heute `advance_round` + Rundenstart, aber die Kamera fährt an die
  WERKSTATT statt an die Grube.
- Die Werkstatt bekommt eine FERTIG-Taste (im Werkstatt-Fenster, Stil der Theken-Tasten); sie fährt
  an die Grube. Sie steht immer an der Werkstatt-Station, nicht nur nach dem Laden.
- Ein wartendes Boss-Angebot liegt in der Grube und ist nicht modal: auch dann erst Werkstatt.

**A3 Den Laden verlässt nur FERTIG.** Solange `phase == Phase.SHOP` und die Kamera an der THEKE
steht, führen Rechtsklick, Rad, Klickzonen anderer Stationen und der Grubenklick NICHT weg (der
Grubenklick als „zweiter Ausgang“ entfällt). Vom System gefahrene Wege (Paket-Öffnung im Hub,
Modul-Einbau über der Grube, Patch-Flug, Lexikon) bleiben erlaubt und kehren an die Theke zurück.
CLAUDE.md „Sichtbar heißt bedienbar“ nennt die Ausnahme.

## Paket B — Charms, HUD, Etappe

**B1 Zinsgroschen** (`Charm.INTEREST_PENNY`): Grundlage ist das Geld UNMITTELBAR VOR dem Kassieren
(vor `round_income`, Rundenenergie und allen Rundenende-Charms), $1 je volle $10, max. $20, Schulden
zählen 0. Keine Verzinsung mehr durch Lohn oder Charms links von ihm; zwei Zinsgroschen zahlen beide
auf dieselbe Grundlage. Der Notgroschen behält seinen laufenden Stand. Gilt in `round_engine`
(Buchung) und in der scene_root-Zeremonie (Anzeige) gleich: beide nehmen den Stand vor dem Kassieren.
Beschreibung in `charm.gd` und Lexikon nachziehen.

**B2 Überflieger** (`Charm.HIGH_FLYER`): zahlt $5 je Exemplar IN DEM MOMENT, in dem ein Balken voll
wird (auch der erste, der Blind; in der Boss-Runde auch das Ziel), einmal je Balken und Runde — die
Hochwassermarke `bars_paid` verhindert Doppelzahlung bei Fumble/Rollback. Gebucht in `GameRun` mit
der Überladung (Buchung vor dem Licht), das Licht ist ein Geld-Komet vom Charm zum Chip-Tray. Fällt
aus `round_end_income_entries` heraus. Ein verlorener Boss nimmt das schon Gezahlte nicht zurück.

**B3 Geld und Energie oben LINKS** in der Hub-Kopfzeile (`HubView`): Geld, dann Energie links, die
Block/Runde-Zeile rechts davon. Der Schuld-Hinweis (`credit_label`) folgt dem Geld.

**B4 Jede dritte Runde ist der Boss**: `LEG_ROUNDS := 2`. Aufschieben spielt weiter eine Runde mehr.
Etappen-Streifen und Roadmap lesen die Konstante; Tests, die 4 hart annehmen, werden auf die
Konstante umgestellt. Balance (Blind-Kurve, Faktor-Anstieg nur noch ×2 vor dem ersten Boss) ist
UNGEMESSEN; nichts nachkalibrieren.

## Paket C — Punkte bis ~1e308, darüber „inf“

Heute: `int` (int64, Überlauf bei ~9,2e18) und `ceili(base * mult * x)`. Ziel wie Balatro:
IEEE-double, Grenze ~1,8e308, darüber `INF`, angezeigt als „inf“.
- Alle PUNKTE-Größen werden `float`: Wertung (`ScoreBreakdown` total, base, Zwischenstände),
  `round_points`, `round_scores`, Blind/Ziel-Vergleiche, Balken (`stages_cleared`, `pay_overcharge`),
  Laufwerte, Prognosen, Log, Hand-Totale in scene_root. Geld, Energie, Kristalle bleiben `int`.
- Gerundet wird mit `ceil()` (float), nie `ceili`; `INF` bleibt `INF`, keine NaN (inf × 0 abfangen).
- EIN Formatierer `ScoreBreakdown.format_points(v: float) -> String`: bis < 1e11 ganze Zahl wie
  heute, darüber wissenschaftlich `1.23e45`, `is_inf` → „inf“. Alle Punkt-Anzeigen nutzen ihn.
- Tests: Wertung mit absurdem Mult läuft über 1e19 ohne Vorzeichensprung, über 1e308 → INF und
  „inf“; Balken/Blind-Vergleich mit INF.

## Ablauf
- Welle 1: Agent A und Agent B parallel. Welle 2: Agent C allein. Danach Durchsicht, EIN voller
  Suiten-Lauf, ein Headless-Boot, Grep auf `Ignoring|Parse Error`.
- Godot-Läufe nur über die Sperre (nie zwei zugleich), nur `-gselect` während der Arbeit.
