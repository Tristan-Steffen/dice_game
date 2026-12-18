# Plan: Die Deals kommen über WALZEN

Stand 2026-12-07, Entwurf. Spieler-Idee: die Deal-Auslage soll weniger trocken sein — die Teile
eines Deals kommen wie aus einem Spielautomaten, und eine schlechte Walze darf man gegen Energie
neu drehen.

## Leitsätze

- **Darstellung, keine neue Zufallsquelle.** `roll_route_offers` würfelt wie bisher; die Walzen
  zeigen nur, was schon gebucht ist (Buchung vor dem Licht). Einzige neue Regel: der NEUDREH.
- **Endzustand zuerst.** Die fertige Karte steht sofort; die Walzen liegen als Maske darüber und
  geben je Stopp ihren Teil frei. Ein Klick stoppt alle — nichts schuldet etwas.
- **Einmal je Auslage.** Die Grube öffnet die Auslage bei jedem Grubenzoom neu
  (`_open_route_choice`); gedreht wird nur beim ersten Öffnen einer Auslage (Schlüssel wie
  `DealDeskView.offers_key`), danach steht die Karte still da.
- **Kurz.** Die ganze Auslage steht nach höchstens ~1,1 s. 30 Deals je Lauf vertragen keine
  Zeremonie.

## 1. Die Walzen einer Karte

Je Karte senkrecht, in der Reihenfolge, in der sie STOPPEN:

| Walze | Standard | Risiko | Knebel | Boss |
|---|---|---|---|---|
| STEMPEL (Zell-Gitter) | ja | ja | ja | — |
| SEELE (Element-Kachel) | — | — | — | ja |
| BONUS (grün) | 2 | 1 | — | — |
| MALUS (rot) | 1 | 1 | 1 | 1 |

Takt über alle drei Karten: erst alle Stempel von links nach rechts, dann alle Boni, zuletzt alle
Mali. Das Gute liegt, bevor das Schlechte fällt — die Spannung sitzt auf der roten Walze.

- Stopp-Abstand je Walze `REEL_STAGGER` ≈ 0,08 s, Laufzeit der ersten `REEL_SPIN` ≈ 0,35 s.
  Rechnung: 3 Stempel + 3 Boni + 3 Mali ≈ 9 Stopps → ~1,05 s.
- Der Blind-Fuß und die Ampel erscheinen erst mit dem Malus der Karte (der Blind hängt an ihm).
- **Werbegeschenk**: die Malus-Walze der Geschenk-Karte stoppt auf einem goldenen LEER-Feld
  („GESCHENKT“) samt Jackpot-Klang — das ist der eine echte Glücksmoment der Auslage.
- Während des Drehens zeigen die Walzen Füllbilder aus dem echten Topf ihrer Art (Klausel-Zeilen
  aus `DealClause.ids_for`/`bonus_ids()`, Stempel-Formen aus `BossStamp.SHAPES`) — reine
  Anzeige, keine Würfel des Spiels.

## 2. Der NEUDREH (die eine neue Regel)

Ist die Auslage gestoppt, trägt jede BONUS- und MALUS-Zeile rechts eine kleine Taste
(Muster: die Neuwurf-Taste auf der Nase des Schwarzmarkt-Fachs). Ein Klick dreht NUR diese Walze
neu und kostet Energie.

- **Preis**: steigend je Runde, 1 ⚡, dann 2, 3 … (`route_reroll_cost()` = 1 + Neudrehs dieser
  Auslage). Flach 1 ⚡ wie im Schwarzmarkt würde zum Fischen nach dem perfekten Deal einladen.
- **Regeln des Zugs**: dieselben wie beim Auslegen — kein Doppel in der Auslage, nichts schon
  in diesem Block Unterschriebenes, Bonus und Malus einer Karte teilen keinen Tag, kein zweiter
  rundenweiser Blind-Aufschlag, nur Klauseln mit Ziel (`_clause_offerable`). Die alte Klausel
  liegt beim Wurf noch aus und schließt sich damit selbst aus (das Muster von
  `reroll_secret_offer`).
- **Nicht drehbar**: der STEMPEL (er ist die Hauptware des Deals; offene Frage unten), die
  Boss-Runde (Konditionen sind die Prüfung, nicht der Handel), die leere Malus-Walze eines
  Werbegeschenks, alles nach der Unterschrift.
- Die gewählte Karte bleibt gewählt, ihre angeheftete Stempel-Lage am Boss-Würfel bleibt
  (der Stempel ändert sich ja nicht); `blind_after` und Ampel rechnen neu.
- Die Werbetrommel bleibt unberührt: sie würfelt beim Auslegen, der Neudreh trifft nie ein
  Geschenk.

## 3. Wellen

### Welle 1 — core/ (GameRun)

- `GameRun.reroll_route_clause(index: int, kind: String, slot: int) -> bool`
  (`kind` = `CARD_BONUS`/`CARD_MALUS`): prüft (`can_reroll_route_clause`), zahlt
  `route_reroll_cost()` über `spend_energy`, zieht neu, schreibt in `route_offers[index]`.
- `_draw_clause(tier, taboo_tags := [])` bekommt den Tag-Bann wie `_draw_bonus` (ein neuer Malus
  darf keinen Tag mit den Boni seiner Karte teilen).
- Zähler `route_rerolls` je Auslage, zurück in `roll_route_offers`.
- `route_view_state()` trägt je Klausel-Zeile `reroll` = {cost, allowed} und je Karte `spin_key`
  (Ids der Auslage), damit die Ansicht nichts rechnet.
- Leerer Topf: der Neudreh verweigert (nichts gebucht), die Taste steht gedimmt — eine
  Wiederholung wäre kein Neudreh.
- Test `test/unit/test_route_reroll.gd`: Preis steigt, Energie fehlt → nichts gebucht, Tag-Bann,
  kein Doppel, Block-Sperre, Geschenk ohne Malus-Walze, Boss-Runde gesperrt, Stempel bleibt,
  `blind_after` folgt.

### Welle 2 — ui/ (RouteChoiceView), die Walzen

- Je Zeile (`Bonus_i`/`Malus_i`), Stempel-Block und Seelen-Kachel ein `ReelMask`-Kind
  (`clip_contents`, ein Streifen aus Füllbildern, endet auf dem echten Inhalt). Der echte
  Inhalt ist darunter fertig gebaut — die Maske stirbt beim Stopp.
- `RouteChoiceView.spin(order)` startet den Takt; `spinning()`, `skip_spin()` (harter Weg,
  Endzustand), Signal `reel_stopped(card, kind, slot)` für Klang und Hub.
- Der Schlüssel `_spun_key`: `open(state)` dreht nur bei neuem Schlüssel; ein Neubau
  derselben Auslage (Grubenzoom, Neudreh einer Nachbar-Zeile) steht still.
- Klick während des Drehens: stoppt alles und wählt NICHT (sonst wählt der Ungeduldige aus
  Versehen).
- Test `test/integration/test_route_choice_view.gd` erweitern: Endzustand liegt unter den
  Masken, `skip_spin` hinterläßt keine Maske, gleicher Schlüssel dreht nicht, Reihenfolge
  Stempel → Bonus → Malus.

### Welle 3 — Neudreh-Tasten, Klang, Probe

- Taste je Zeile (`Reroll_bonus_i`/`Reroll_malus_i`), gedimmt ohne Energie, Preis „1 ⚡“
  in `CasinoStyle.ENERGY`. Meldung `clause_reroll_requested(index, kind, slot)` →
  `scene_root._on_route_clause_reroll` bucht über `reroll_route_clause` und läßt nur diese
  Walze drehen (`spin_one`). Der ⚡-Abgang ist ein Verlust und fliegt kein Licht (wie jeder
  Neuwurf).
- Klicks: die Karten liegen in der Grube und sind ihr eigener Weiterleitungs-Fall
  (`_pit_forwards_pixel`) — die Tasten erben das; die Deal-Wahl ist schon ihre eigene
  Station (*Sichtbar heißt bedienbar*), keine neue Ausnahme nötig.
- Klang (`SfxBank`, Synth/Electro): Rattern je laufender Walze leise, Stopp-Klack je Walze
  (Bonus heller, Malus tiefer), Jackpot-Akkord beim Geschenk, Neudreh-Anlauf.
- Probe `tools/godot_deal_reel_probe.gd` → `E:/Generated Images/Fumble/deal_walzen_2026-12-07/`:
  Bilder mitten im Takt (nach Stempeln, nach Boni), Endstand, ein Neudreh, Geschenk-Karte.
- Wurzel-CLAUDE.md: Punkt *Die DEAL-WALZEN* unter den Invarianten, Verweis aus *Der BOSS-WÜRFEL*.

## 4. Offene Fragen an den Spieler

1. **Darf der STEMPEL neu gedreht werden?** Vorschlag: nein in v1 — er ist die Hauptware, und
   ein drehbarer Stempel macht den Knebel zum Fischteich. Alternativ teurer (2 ⚡ Grundpreis).
2. **Preis-Leiter**: 1, 2, 3 … je Auslage — oder flach 1 ⚡ mit Deckel (z. B. drei Neudrehs je
   Runde)?
3. **Boss-Runde**: drehen die Walzen dort auch (Seele + Kondition, ohne Neudreh), oder bleibt
   sie bewußt still und ernst?
4. **Kamera**: startet der Takt sofort beim Öffnen oder erst, wenn die Kamera an der Grube
   steht? Vorschlag: erst nach der Landung, sonst dreht die Hälfte ungesehen.
