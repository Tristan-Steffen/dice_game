# Der Topf: eine Kristall-Währung, drei Bündel nach dem Boss

Stand 2026-12-19. Ersetzt in `plan_topf_kristalle.md` die Sorten je Kristall und in
`plan_topf_nach_boss.md` den Satz „Keine Karte, keine Wahl“. Alles andere dort gilt weiter
(Faktor, Fumble-Faktor, nur nach dem Boss-Sieg, Live-System).

## Warum
Drei Sorten im Haufen waren Auskunft ohne Entscheidung. Jetzt gibt es EINE Zahl (den Wert des
Topfs), seltene Kristalle als Moment beim Einzahlen, und die Entscheidung liegt dort, wo sie
zählt: beim Auszahlen. Das Muster „3 Optionen, 1 Wahl“ kennt der Spieler von den Paketen.

## Regeln

### Kristalle
- Jeder Kristall zieht statt einer Sorte eine STUFE: einfach (Wert 1, 88 %), selten (Wert 3,
  10 %), Hauptgewinn (Wert 10, 2 %). Mittel 1,38 je Kristall. [V]
- Die ZAHL der Kristalle je Einzahlung bleibt wie heute (`amount_for`), ebenso Faktor und Inkrement.
- Der Wert des Topfs ist die Summe der Stufenwerte. Die Zählleiste zeigt Faktor und Wert.
- Farben nach dem Farbgesetz: einfach weiß (die Farbe des Topfs), selten gold (liest sich als
  Mult), Hauptgewinn pink (liest sich als Krit). Grün und Rot bleiben Geld und Verlust.
- Fumble: die Hälfte der Kristalle geht verloren, je Kristall ZUFÄLLIG gezogen (ohne Zurücklegen
  über alle Stufen), nicht die Hälfte je Stufe. Ein Hauptgewinn kann also fallen oder bleiben.
- Was bisher „Kristalle“ zählt, zählt weiter die Zahl, nicht den Wert: Live-System, Archiv
  (Zuwachs = neu gezogene Kristalle, nicht Kopien je Stufe), Backup, Rollback. Snapshot hebt den
  Wert beim Nehmen.

### Preise
- Alles hat einen Preis in Wert-Punkten, hergeleitet aus EINER Quelle: `POINTS_PER_DOLLAR` = 3,
  Energie = 6. Ware kostet ihren Ladenpreis × 3 × `WARE_DISCOUNT` (0,75): wer Ware nimmt, bekommt
  mehr Gegenwert als in bar, wie bei den Nebenwetten (`SideBet.WARE_BONUS`). [V]
- Ware sind Stempel (nach Größe), Module (nach Rarität) und Seelen-Karten (nach Rarität; fehlt
  ein Ladenpreis, eine Tabelle je Rarität). Patches sind NICHT dabei (sie brauchen eine Platzwahl).
- Zum Vergleich: heute sind 2 Kristalle $1, 4 eine Energie, 12 ein Stück Ware.

### Die drei Bündel
Gewürfelt beim Boss-Sieg, sobald die Einzahlung des Bosses liegt; was gezeigt wird, wird gebucht.
Jedes Bündel gibt denselben Wert W = Wert × (1 + Snapshot) aus:
1. **Kasse**: etwa 70 % Geld, 30 % Energie; Energie nur, soweit die Bank sie faßt.
2. **Ware**: Stempel und Module im Wechsel, das teuerste bezahlbare zuerst, bis nichts mehr
   paßt; der Rest als Geld.
3. **Hauptgewinn**: EINE Seelen-Karte der höchsten bezahlbaren Rarität (kein Unikat im Besitz),
   der Rest als Geld. Ist keine Seele bezahlbar: das eine teuerste Stück Ware.

- Zwei Bündel sind nie gleich; fiele eines mit einem anderen zusammen, wird es energielastig.
- Reicht W nicht für das billigste Stück Ware, gibt es keine Wahl: die Kasse zahlt von selbst.
- Ein Rest unter $1 bleibt als einfache Kristalle liegen, der Faktor fällt auf ×1.
- Ein volles Lager sperrt nichts: Stempel und Seelen warten in `store_waiting`.

### Der Boss gibt keine Seele mehr
- Der Lohn des Bosses ist allein seine Einzahlung (`BOSS_POT_NUMBER + postponed`) und das Recht,
  den Topf zu Bündeln zu verschmelzen. `boss_soul`, die Seele im `boss_offer` und die Seelen-Karte
  aus `grant_boss_reward` entfallen; Seelen kommen nach dem Boss nur noch über den Hauptgewinn.
- Die Boss-Karte (`BossOfferView`) und der Hub zeigen statt der Seele den Wert des Topfs und die
  Spanne der Boss-Einzahlung; AUFSCHIEBEN hebt diese Spanne.
- Die Wahl nach dem Boss (Expansion, Patch, Firmware) und das Nachfüllen der Schubfächer bleiben.
- Mit dem Live-System (Topf wird nie genommen) bringt der Boss damit nur noch diese Wahl.

## Zeremonie (scene_root, modal wie bisher das Nehmen)
1. Kamera an die Grube, die Einzahlung des Bosses fällt (wie heute).
2. Das Glas öffnet, die Platte hebt den Haufen; die Kristalle steigen auf und ziehen über der
   Mitte der Grube zu EINEM Licht zusammen (`PotBlobBody`: Größe nach Wert, weiß mit goldenen und
   pinken Funken je nach Stufen im Haufen).
3. Das Licht teilt sich in drei, die als Bündel-Karten in der Grube stehen (`PotBundleView`:
   Name, Inhalt als Zeilen in den Kennfarben). Hover hebt, Klick wählt.
4. Die beiden anderen verlöschen, das gewählte zerfällt in seine Stücke: Geld und Energie reisen
   als Licht, Stempel und Seelen fliegen ins Lager (`_fly_pack_to_store`), Module warten auf
   ihren Einbau.
- Ein Klick während 1 und 2 springt zur stehenden Wahl; die Wahl selbst braucht den Klick aufs Bündel.
- Ohne Wahl (kleiner Topf) endet 2 damit, daß das Licht direkt in Geld und Energie zerfällt.
- Bewegungs-Gesetz, Ausnahme Topf, wird umgeschrieben: die Kristalle steigen durchs Glas und
  verschmelzen über der Grube zu einem Licht, das sich in drei Bündel teilt; das gewählte wird zu
  Stücken, die als Licht reisen bzw. im Trage-Bogen ins Lager fliegen.

## Code
- `Pot`: `crystals` je Stufe (`TIERS`, `VALUE`, `DRAW_CHANCE`), `value()`, `total()` bleibt die
  Zahl; `shatter(share, rng)` zieht je Kristall; `take(spent)` zieht den ausgegebenen Wert ab und
  läßt den Rest als einfache Kristalle. `WARES`, `PRICE`, `pieces`, `GOODS_STAMP_CHANCE` entfallen.
- `PotBundle` (neu, `core/`, rein): `roll(run, value, rng)` liefert drei Bündel
  `{id, name, items, spent}`, `items` als `{kind, amount | pack | part}`; die Preise stehen dort.
- `GameRun`: `boss_soul` und die Seele im Angebot entfallen (auch `leg_state()`, `sim_ban`);
  `grant_boss_reward` würfelt `pot_offers` zusammen mit `pot_payout_pending`;
  `take_pot(index)` bucht das Bündel atomar (ungültig: nichts gebucht) und löscht die Angebote.
  `advance_round` nimmt einen noch offenen Topf als Kasse. `pot_state()` meldet `value`, die
  Stufen und `offers`.
- `RoundEngine.take_pot(index)`; die Bots wählen über einen Haken (Vorgabe: Kasse). Der Simulator
  läuft dafür NICHT.
- `table/`: `PotFloorBody` färbt nach Stufe und fährt das Verschmelzen (`merge`), `PotBlobBody`
  neu, `PotCounterBody` zeigt Faktor und Wert.
- `ui/`: `PotBundleView` neu (meldet Rechtecke und Hover, scene_root stellt die Körper),
  `PotReadoutView`, `NextWareView` und Lexikon auf Stufen und Wert; Patch-Texte (Snapshot).
- `scene_root`: `_pot_payout_hold` hält bis zur Wahl, `_handle_pot_payout_input` wählt,
  `_on_pot_released` verteilt nach `items`.

## Bau in Phasen
1. Kern: `Pot`, `PotBundle`, `GameRun`, `RoundEngine`, Bots, Unit-Tests (`test_pot`, neu
   `test_pot_bundle`, `test_game_run`, `test_round_engine`, `test_sim_run`, `test_fumble_content`).
2. Körper und Anzeigen: Stufenfarben, Zählleiste, Readout, Lexikon samt ihren Tests.
3. Zeremonie und Wahl: `PotBlobBody`, `PotBundleView`, scene_root; Boot-Check, Sichtprobe an der Grube.
4. CLAUDE.md (Wurzel, `core/`, `table/`, `ui/`) umschreiben, ein voller Suiten-Pass.

## Offen, ungemessen
- Alle Zahlen mit [V] sind geschätzt. Die Preise halten den Geld- und Energiewert je Kristall
  etwa auf dem heutigen Stand; Ware wird durch den Rabatt etwas billiger als heute.
- Seelen nach dem Boss gibt es nur noch im Hauptgewinn; ein kleiner Topf bringt also keine. Ob
  das zu karg ist, zeigt erst das Spielen.
- Fällt die Kasse im Vergleich immer ab oder gewinnt sie immer, ist `WARE_DISCOUNT` der Hebel.
