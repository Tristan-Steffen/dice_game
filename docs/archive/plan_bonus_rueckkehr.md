# Plan: Die BONUS-KLAUSELN kehren zurück — gewichtet nach Stärke

Spieler-Entscheid 2026-12-01 (abends). Am selben Tag waren alle 43 Bonus-Klauseln samt
ihren Mechaniken und der Charm Winkeladvokat gelöscht worden (Nachtrag in
`docs/archive/plan_boss_wuerfel.md`). Sie kommen ALLE zurück. Neu ist nur, WIE sie auf die
Deal-Karten fallen.

## Regel

- **Jede Deal-Karte der Runden 1–5 trägt wie heute**: einen Malus ihrer Stufe (das
  Werbegeschenk streicht den des mittleren) und ihren STEMPEL. Dazu kommen Boni:
  - **Standardvertrag**: IMMER ein Bonus, mit `SECOND_BONUS_CHANCE` 35 % ein zweiter.
  - **Risikovertrag**: mit `RISK_BONUS_CHANCE` 50 % ein Bonus, sonst keiner.
  - **Knebelvertrag**: nie ein Bonus.
  - Boss-Konditionen: kein Bonus, wie heute.
- **EIN Topf, gewichtet nach Stärke**: die Boni werden nicht mehr nach der Stufe der
  Karte gezogen, sondern alle 43 aus einem Topf, jede mit ihrem GEWICHT
  (`DealClause.weight`): je stärker, desto seltener. Fünf Klassen, vorläufig
  `BONUS_WEIGHTS` = 12 / 8 / 5 / 3 / 1. Ausgang ist die alte Stufe (ONE → 12 oder 8,
  TWO → 8 oder 5, THREE → 3 oder 1); innerhalb der Stufe entscheidet die
  tatsächliche Stärke der Klausel. Die fertige Tabelle steht im Bericht und im
  Nachtrag dieses Plans — sie ist zum Drehen gedacht.
- Die alten Ziehregeln gelten weiter: kein Bonus teilt ein Tag mit dem Malus
  SEINER Karte, keine Klausel liegt doppelt in der Auslage, keine, die in diesem
  Block schon unterschrieben ist, `_clause_offerable` (Großer Speicher bei voller
  Bank usw.). Läuft der Topf leer, sind Wiederholungen erlaubt.
- Alle Wirkungen kehren unverändert zurück — mit EINER Ausnahme: die EICHUNG senkt
  den Blind nur noch IHRER Runde (−10 %, `Scope.ROUND`), wie seit heute die
  Blind-Aufschläge nur ihre Runde heben. Ein dauerhafter Nachlaß wäre das Spiegelbild
  dessen, was gerade gestrichen wurde.
- Der Charm WINKELADVOKAT kommt mit zurück (Bonus-Klauseln wirken doppelt), samt
  Modell und Texturen.

## Quelle

Der letzte Commit (`HEAD`) trägt den vollständigen alten Stand: `git show
HEAD:<pfad>` liefert jede Datei, wie sie vor den Wellen von heute war. Daraus wird
ÜBERTRAGEN, nicht zurückgespielt — der Arbeitsbaum hat seither den Boss-Würfel, die
Stempel, die Deal-Wahl am Hub, runden-eigene Blind-Aufschläge und andere fremde
Wellen (Nebenwetten). Nichts davon darf verlorengehen. Die Hitze kommt NICHT zurück.

- `scripts/data/deal_clause.gd`: `enum Kind`, `kind`, `_bonus`, `Scope.BLOCK`
  (Stammkunde), die 43 Fabriken samt Ids, `all()`, die verdoppelten Zeilen in
  `text_for(id, factor)`; neu `weight`.
- `scripts/core/game_run.gd` und die anderen core-Dateien: alles, was der
  Lösch-Bericht nennt (Nachtrag in `docs/archive/plan_boss_wuerfel.md`) — Abfragen, Zustand,
  Konstanten, `deal_bonus_factor` samt `boost`, Freie Hand, Glück auf Zeit, Freies
  Blättern, Kennerblick, Gratis-Charm, Goldener Handschlag, Kaltverfestigung,
  gestempelte Module, Lohnfortzahlung, Wechselstube, Zinsen, Goldader, Doppellader,
  Rückversicherung, Quotenbonus, Stammkunde.
- `scripts/scene_root.gd`: die Zeremonien und Melde-Stellen, die mit ihnen fielen
  (Energie-Salve bei der Unterschrift, Pfandflasche, Goldener Handschlag,
  Ankerklausel, Versicherungsbetrug, Lohnfortzahlung, die Zeilen der
  Auszahlungs-Seite, Rückversicherung, mehrere Energie je Stufe).
- ui/: `DealTokenRow` (grüner Ring, „+“), `CasinoStyle.DEAL_BONUS`, Lexikon,
  `ShopController` (Gratis-Charm, Freies Blättern, Kennerblick), die Zeile
  „Freie Hand“ im Zähler der Paket-Auswahl.
- Die Glücks-Station bekommt ihr echtes `free_bonus` zurück.
- `assets/models/shyster.glb`, `shyster_0..3.jpg` samt `.import`: aus `HEAD`
  zurück in den Arbeitsbaum (`git show HEAD:<pfad> > <pfad>`; kein Index, kein
  Commit), danach einmal `--import`.

## Neu

- `GameRun._draw_card(tier, treat)`: Malus wie heute, dann die Boni nach der Regel
  oben über `_draw_bonus(taboo_tags, taken)` (gewichteter Zug). Karte wieder mit
  `CARD_BONUS`; `route_view_state()` je Karte `bonus` (Name, fertiger Text mit
  Winkeladvokat-Faktor).
- `blind_after_offer` rechnet die Eichung als Runden-Faktor mit.
- `RouteChoiceView`: unter dem Stempel die Bonus-Zeilen grün, dann der Malus rot;
  die Schrift-Leiter (`_fit_units`) muß zwei Boni, einen Malus und den Stempel
  tragen, ohne daß etwas abgeschnitten wird.
- `take_route(index, face, cell, turns)` unterschreibt Boni und Malus zusammen.

## Tests

- Aus `HEAD` zurück, was die Lösch-Welle strich oder ausdünnte
  (`test_deal_clause_text`, `test_contract_boosters`, `test_new_deals`,
  `test_game_run`, `test_deal_token_row`, `test_shop_controller`,
  `test_pack_choice`, `test_luck_die`, `test_module_pack` …), angepaßt an den
  heutigen Stand (Lage beim Unterschreiben, runden-eigene Blind-Aufschläge und
  Eichung).
- Neu: Auslage über viele Würfe — Standard hat 1–2 Boni, Risiko 0–1, Knebel 0,
  Boss 0; kein Tag-Paar auf einer Karte; die Häufigkeit folgt dem Gewicht (eine
  Klausel mit Gewicht 12 fällt deutlich öfter als eine mit 1); jede der 43 kann
  fallen.

## Doku

Je EIN datierter Satz an den Stellen, die heute „gelöscht“ sagen (Wurzel-`CLAUDE.md`,
`scripts/core/CLAUDE.md`, `scripts/data/CLAUDE.md`, `scripts/ui/CLAUDE.md`), der
Punkt „Der BOSS-WÜRFEL“ mit der neuen Karten-Regel, ein Nachtrag hier mit der
Gewichts-Tabelle.
Probe: ein Bild der Deal-Wahl mit Boni auf den Karten nach
`E:/Generated Images/Fumble/bonus_rueckkehr_2026-12-01/`.

## OFFEN

- Die Gewichte sind eine erste Schätzung.
- Ob der zweite Bonus des Standardvertrags aus einer schwächeren Klasse kommen soll.

## Umgesetzt am 2026-12-01

Alle 43 Bonus-Klauseln, der Winkeladvokat (samt `shyster.glb` und Texturen) und jede
Mechanik, die nur sie speisten, sind aus `HEAD` übertragen. Abweichungen und Ergänzungen:

- Gewichte als EINE Tabelle in `DealClause.BONUS_CLASS` (id → Klasse), die Klasse liest
  `BONUS_WEIGHTS` 12/8/5/3/1 und landet in `DealClause.weight` (Malus 0). Der Topf ist
  `DealClause.bonus_ids()` (einmal gebaut), gezogen wird in `GameRun._draw_bonus` über
  `GameRun.pick_weighted_clause`; die Zahl je Karte würfelt `GameRun.bonus_count_for(tier)`.
- Läuft der Topf leer, darf sich ein Bonus wiederholen - aber nie auf derselben Karte und
  nie mit einem Tag des Malus seiner Karte (die alte Regel ließ das Tag im Rückfall fallen).
- `ids_for(tier, kind = MALUS)`: ohne Art zieht es wie bisher den Malus-Topf.
- Eichung `Scope.ROUND`, Text „Blind −10 %.“ (Winkeladvokat „Blind −19 %.“), gerechnet in
  `round_blind_factor(id, boost)`, das `_round_goal_factor` und `blind_after_offer` teilen.
- Pfandflasche, Startkapital und Dynamo teilen sich `_play_deal_energy_volley`.
- `TAG_SERIES` (ohne Träger) bleibt fort.
- Kommentar korrigiert: Freie Hand gilt jedem Paket der Runde (so rechnete HEAD schon).

Gewichts-Tabelle (Summe 302; Klasse 12 ≈ 4 %, Klasse 1 ≈ 0,3 % je Zug aus dem vollen Topf):

| Klausel | Wirkung | alte Stufe | Gewicht |
|---|---|---|---|
| Freies Blättern | Blättern 3× gratis. | 1 (Standard) | 12 |
| Glückstag | Glück +3 diese Runde. | 1 (Standard) | 12 |
| Lohnfortzahlung | Jede Hand: +$2. | 1 (Standard) | 12 |
| Pfandflasche | +1 ⚡ je geöffnetem Paket. | 1 (Standard) | 12 |
| Rampenlicht | Eine Kombination im Rampenlicht. | 1 (Standard) | 12 |
| Rückkaufrecht | Charms: voller Verkaufspreis. | 1 (Standard) | 12 |
| Rückversicherung | Wette verloren: Einsatz zurück. | 1 (Standard) | 12 |
| Sparprämie | +$1 je übrigem Würfel. | 1 (Standard) | 12 |
| Startkapital | +1 ⚡ sofort. | 1 (Standard) | 12 |
| Versicherungsbetrug | Fumble: +$15. | 1 (Standard) | 12 |
| Vorschuss | +$12 sofort. | 1 (Standard) | 12 |
| Glückspfennig | Glück +1. | 1 (Standard) | 8 |
| Hausgutschein | 1 Charm gratis. | 1 (Standard) | 8 |
| Probelauf | Prägen: +1 Mal. | 1 (Standard) | 8 |
| Skonto | Laden −20 %. | 1 (Standard) | 8 |
| Ankerklausel | Erster Fumble verziehen. | 2 (Risiko) | 8 |
| Doppellader | +2 ⚡ je Überladung. | 2 (Risiko) | 8 |
| Eichung | Blind −10 %. | 2 (Risiko) | 8 |
| Hinterzimmer-Kontakt | Schwarzmarkt: −1 ⚡ je Ware. | 2 (Risiko) | 8 |
| Quotenbonus | Nebenwetten ×2. | 2 (Risiko) | 8 |
| Rechenwoche | Glück +6 diese Runde. | 2 (Risiko) | 8 |
| Seelenmarkt | Laden-Würfel mit Seele. | 2 (Risiko) | 8 |
| Wechselstube | +$3 je ⚡. | 2 (Risiko) | 8 |
| Zinsen | +$1 je $10 Besitz. | 2 (Risiko) | 8 |
| Überstunden | 3 Module: +1 Auslösung. | 2 (Risiko) | 8 |
| Glückssträhne | Glück +2. | 2 (Risiko) | 5 |
| Goldener Handschlag | Blind mit 1 Hand: 1 Würfel wird Gold. | 2 (Risiko) | 5 |
| Großer Speicher | +5 ⚡ Platz. | 2 (Risiko) | 5 |
| Happy Hour | Alles Geld ×2. | 2 (Risiko) | 5 |
| Hochspannung | +3 Überladungs-Stufen. | 2 (Risiko) | 5 |
| Kaltverfestigung | Ausgelöste Seiten +1. | 2 (Risiko) | 5 |
| Alles auf Rot | Alles Geld ×3. | 3 (Knebel) | 3 |
| Blankoscheck | +$40 sofort. | 3 (Knebel) | 3 |
| Freie Hand | Pakete: +1 Wahl. | 3 (Knebel) | 3 |
| Gezinkter Glückswürfel | 1. Paket: Glückswürfel maximal. | 3 (Knebel) | 3 |
| Glückskind | Glück +3. | 3 (Knebel) | 3 |
| Goldader | +$10 je Überladung. | 3 (Knebel) | 3 |
| Sonderlieferung | Glück +10 diese Runde. | 3 (Knebel) | 3 |
| Stammkunde | Laden −15 % bis zum Boss. | 3 (Knebel) | 3 |
| Kennerblick | Laden: 1 legendärer Charm. | 3 (Knebel) | 1 |
| Meisterprägung | Prägen unbegrenzt. | 3 (Knebel) | 1 |
| Supraleiter | Überladung unbegrenzt. | 3 (Knebel) | 1 |
| Vollbestückung | Module ×2. | 3 (Knebel) | 1 |

Probe `tools/godot_boss_stamp_probe.gd` → `E:/Generated Images/Fumble/bonus_rueckkehr_2026-12-01/`
(`0b_schwerste_karte.png`: zwei lange Boni, ein langer Malus und der Knebel-Stempel auf jeder Karte,
nichts abgeschnitten).
