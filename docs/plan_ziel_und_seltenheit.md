# Plan: Ziel statt Boss, Chance statt Hebung, keine Gems

Stand 2026-12-28. Ersetzt in `plan_endlose_balken.md` die Bosse, die Hebungen und den Mengen-Bonus; `plan_gems.md`, `plan_topf_beute.md`
und der Gem-Teil von `plan_ringbus.md` sind damit überholt. Regeln, ihre Gruppen, Biß-Filter, Blöcke, Hände und Laden bleiben.

**[E]** vom Spieler entschieden · **[V]** Vorschlag, gebaut und offen für Einspruch · **[U]** geschätzte Zahl, ungemessen.

## 1. Warum
Das Ziel einer Etappe war unklar: Balken füllen UND danach auf demselben Balken einen Boss schlagen. Und neun sichere Hebungen
machten jedes Stück legendär. Künftig hat jede Etappe EIN Ziel an EINEM Balken, und die Seiten verschieben Chancen.

## 2. Das Ziel
- **[E]** Keine Bosse mehr. Jede Etappe nennt ein ZIEL: so oft muß die MITTE voll werden. Vorher ohne Hand = verloren.
- **[E]** Ist es erreicht, ist die Etappe GESICHERT; alles danach ist Zugabe. Sie endet mit der letzten Hand oder mit BEENDEN.
- **[E]** Die volle Mitte verhält sich wie eine Seite: sie beginnt neu, einen Abschnitt länger (3, 4, 5 …), mit einer Regel mehr, die
  der Spieler aus zweien wählt. Überschuß verfällt an der Grenze des Durchgangs, wie überall.
- **[E]** Ziele der sechs Etappen: 1, 1, 2, 2, 3, 3. **[V]** Endlos bleibt es bei 3.
- **[V]** Solange das Ziel offen ist, bekommt die Mitte keine Regel der Gruppe BLOCK (daran darf eine Etappe nicht scheitern).
- **[V]** BEENDEN geht auch, während eine Regel zur Wahl steht. Die Rückfrage bei übrigen Händen bleibt.

| Etappe | Ziel | Abschnitte bis zum Ziel | Punkte bis zum Ziel | vorher (Balken + Boss) |
|---|---|---|---|---|
| 1 | 1× | 3 | 600 | 1.200 |
| 2 | 1× | 3 | 870 | 2.040 |
| 3 | 2× | 7 | 2.940 | 3.470 |
| 4 | 2× | 7 | 4.270 | 5.900 |
| 5 | 3× | 12 | 10.610 | 10.020 |
| 6 | 3× | 12 | 15.390 | 17.040 |

`BASE_GOAL` 600 (ein Durchgang zu drei Abschnitten), `STAGE_GROWTH` sinkt von 0,7 auf 0,45 **[U]**, weil die Zahl der Durchgänge mitwächst.
Die Sprünge zu Etappe 3 und 5 sind gewollt, aber die erste Stelle zum Nachstellen.

## 3. Was die Mitte zahlt
- **[E]** Nur die Mitte zahlt, je vollem Abschnitt EIN Stück. Vorher sichtbar ist nur seine ART: Stempel, Modul, Essenz, Charm, Chips,
  Energie. Die SELTENHEIT wird erst gewürfelt, wenn der Abschnitt voll ist, und zeigt sich, wenn das Stück in die Grube fällt.
- **[E]** Der LETZTE Abschnitt eines Durchgangs ist der große. **[V]** Sein Stück beginnt bei selten statt gewöhnlich, ein Modul darin hat
  Stufe II, und dazu fallen $20 in Chips. Ab dem zweiten Durchgang einer Etappe kann er auch Projektor oder Powerbank sein (feste
  Seltenheit, vorher mit Namen sichtbar).
- **[V]** Die Arten eines Durchgangs sind verschieden, soweit es reicht; sie werden zu seinem Beginn ausgelegt.
- Findet ein Stück keinen Platz, gilt, was heute gilt (Tausch bzw. Ladenpreis).

### Rechts: SELTENHEIT
- **[E]** Je vollem Abschnitt rechts steigt die AUFSTIEGSCHANCE p. Jedes Stück beginnt gewöhnlich und würfelt p; gelingt es, steigt es eine
  Seltenheit und würfelt wieder, bis legendär. Es zählt der Stand beim Verdienen: früher investieren hilft mehr.
- p = (s + 1) / (s + 9), s = volle Abschnitte rechts in dieser Etappe **[U]**.

| s | p | gewöhnlich | selten | episch | legendär |
|---|---|---|---|---|---|
| 0 | 11 % | 89 % | 10 % | 1 % | 0,1 % |
| 2 | 27 % | 73 % | 20 % | 5 % | 2 % |
| 5 | 43 % | 57 % | 24 % | 10 % | 8 % |
| 9 | 56 % | 44 % | 25 % | 14 % | 17 % |

- **[V]** Gibt es die Art in der gewürfelten Seltenheit nicht (Charms kennen kein Episch), nimmt sie die nächstniedrigere, erst dann die höhere.

### Links: MENGE
- **[V]** Ohne Gems wird sie der Zwilling der rechten Seite: je vollem Abschnitt +25 % **[U]** Chance, daß jedes Stück DOPPELT kommt: dieselbe Art, eigens
  gewürfelt in Seltenheit und Inhalt. Über 100 % ist das zweite sicher und der Rest die Chance auf ein drittes. Auch die $20 des großen
  Abschnitts zählen als Stück. Es gilt der Stand beim Verdienen.

## 4. Keine Gems
- **[E]** Gems gibt es nicht mehr: keine Einzahlung je Hand, kein Wert, keine Preisleiter, keine Gewinne am Etappenende, kein Sofortgewinn.
- **[E]** In der Grube liegt nur, was die Mitte verdient hat: Stücke und Chips. Sie gehören dem Spieler am Etappenende; dann steigen sie auf und
  fliegen heim (die Zeremonie bleibt, ohne Verschmelzen und Auswerfen).
- **[V]** Ein Fumble kostet die Hand samt Einsatz und n zufällige Stücke Beute, n = Nummer des Fumbles dieser Etappe. Liegt nichts, kostet er nur
  die Hand. Die fünf Lampen zählen weiter mit.
- **[E]** Rechts der Grube weicht die Gewinntafel der CHANCENTAFEL: die vier Seltenheiten mit ihren Prozenten.
- **[V]** Geparktes verliert seine Gem-Teile: Wetten setzen nur noch Beute, Patches und Expansions, die Gems verändern, werden gelöscht oder auf
  Beute umgestellt. Die Schalter bleiben aus.

## 5. Was auf Bosse gebaut war
| Heute | Künftig |
|---|---|
| „erste Hand der Etappe und erste am ersten Boss“ | „erste Hand der Etappe und erste an der Mitte unter einer Regel“ (ihr zweiter Durchgang, wie zuvor) **[V]** |
| Elmsfeuer „am Boss +3“ | „unter einer Regel +3“ (der gewählte Balken trägt eine) **[V]** |
| Sturmglas | „Elmsfeuer wirkt immer wie unter einer Regel.“ |
| Boss-Geld | $20 im großen Abschnitt, fallen in die Grube |
| Boss-Fach im Schwarzmarkt | TRESOR, öffnet nach der ersten gewonnenen Etappe **[V]** |
| roter Tisch am Boss | entfällt |

Der Klassenname `BossStamp` (Stempel-Form) ist alt und bleibt.

## 6. Der Tisch
- **Mitte.** Oben links `ZIEL 1×`, bei mehreren `ZIEL 0 / 2`, erreicht `GESICHERT`; oben rechts Punkte. Unter jedem Abschnitt seine Art, am großen
  zusätzlich `$20`. Verdiente Abschnitte zeigen, was es wurde, in der Farbe der Seltenheit; Zerstörtes durchgestrichen. Regeln als Schilder und
  „danach: A oder B“ wie an den Seiten; die Regelwahl steht am Balken selbst.
- **Seiten.** Links `MENGE +50 %`, Fußzeile „50 % Chance auf ein zweites Stück“. Rechts `SELTENHEIT 27 %`, Fußzeile „27 % Aufstieg je Stück“. In der
  Vorschau einer Hand steht der neue Stand, zum Beispiel „27 % → 33 %“.
- **Chancentafel** rechts der Grube: LEGENDÄR, EPISCH, SELTEN, GEWÖHNLICH in ihren Farben mit Prozent, unten die Aufstiegschance. Zeigt der Spieler
  mit einer Hand auf den rechten Balken und füllt sie einen Abschnitt, stehen die neuen Prozente da, Besseres grün. Fällt ein Stück, blitzt seine Zeile.
- **Grube.** Das Licht läuft vom Abschnitt zur Grube, das Stück fällt, dann steht seine Seltenheit kurz als farbiges Wort darüber. Ein Doppel
  fällt danach, mit einem Blitz am linken Balken. Die Stücke liegen über den ganzen Boden, nicht mehr nur am Rand.
- **Zählleiste.** Das Zählwerk entfällt; Hand-Zähler und Fumble-Lampen bleiben auf dem Rahmen.

## 7. Bau
1. **Regeln** (`core/`, `data/`, Simulator nur lauffähig, Unit-Tests).
2. **Tisch, Texte, Lexikon, CLAUDE.md**, dann ein voller Testlauf und ein gerendertes Durchspielen.

## 8. Offen
- Alle Zahlen sind ungespielt. Ohne Gems fallen je Etappe geschätzt zwei bis drei Stücke weg; ob Geld und Beute reichen, zeigt erst das Spielen.
  Knöpfe: `AMOUNT_STEP`, die Formel für p, die $20, `STAGE_GROWTH`.
- Nach dem Ziel kostet Weiterspielen nur bei einem Neuwurf etwas. Fehlt dem Lauf der Höhepunkt, kann in Etappe 6 ein einzelner Boss zurückkehren.

## 9. Bauvertrag
### `Stage` (rein)
- `BOSS` heißt `CENTER`. `_init(goal, quota, kinds)`; `quota` ist die Zahl der Durchgänge. Weg: `boss*`, `bosses_beaten`, `spare_lifts`, `lifts`.
- `secured()` = Durchgänge der Mitte ≥ `quota`. `quota_done()`, `quota`. EIN Verlustgrund. `points_needed()` summiert die Durchgänge bis zum Ziel,
  `min_hands_to_win()` = offene Durchgänge.
- `amount_chance()` (0,25 je Abschnitt), `rise_chance()` (p), beide aus `total`. `static odds_at(sections) -> {tier: Anteil}`; Tafel und Würfeln
  lesen dieselbe Funktion. Vorschau über `preview(...)`: neue Chancen im Beleg.
- Jeder Balken hat `kinds` (nur Mitte gefüllt): je Abschnitt `{kind, big, money}`; `earned`: was daraus wurde.
### `StageRewards`
- `roll_kinds(run, stage, rng)` legt einen Durchgang aus; `roll_pieces(run, stage, slot, rng) -> Array` würfelt beim Verdienen Seltenheit, Inhalt und
  Doppel. `lift*` und `*_TIERS` entfallen.
### `GameRun`
- Buchung vor dem Licht: `assign_hand` bucht Punkte, würfelt die Stücke, legt sie in `pot.loot` und meldet sie im Beleg (`pieces`: je Abschnitt
  `{section, item, extra}`). Dasselbe bei gesenkten Zielen (Galgenfrist).
- `Pot` hält nur noch `loot`. Weg: Gems, `pay_hand_gems`, `pot_prizes`, `take_bonus`, Preise, `MINT_CHANCE`, `boss_money`. `take_pot()` gibt die Beute.
- `stage_state()` trägt alles, was die Ansicht braucht, samt `quota`, `quota_done`, `odds`, `amount_chance`, `rise_chance`.
