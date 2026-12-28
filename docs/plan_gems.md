> **Überholt durch `plan_ziel_und_seltenheit.md` (2026-12-28):** Gems gibt es nicht mehr; in der Grube liegt nur die Beute der Mitte.

# Plan: Gems statt Kristalle

Stand 2026-12-20: beschlossen und gebaut (2026-12-20). Ersetzt in `plan_topf_kristalle.md` das Einzahlen (Regel 2), die Stufen und den Körper der Kristalle; Faktor, Nehmen nach dem Boss, Bündel und Haufen (`plan_topf_buendel.md`, `plan_topf_nach_boss.md`, `plan_topf_haufen.md`) bleiben. `[U]` = geschätzt, ungemessen (der Simulator läuft nur auf Ansage).

**Überholt durch `plan_wetten_aus_dem_topf.md` (2026-12-22):** der Fumble-Anteil steigt je Fumble der Etappe, und nach
dem Boss bleibt kein Rest liegen.

## 1. Warum
- Der Topf soll sich wie ein Schatz anfühlen: viele kleine, verschieden glitzernde Steine statt weniger großer.
- Kristalle kamen nur aus vollen Balken; knapp darunter gab eine Hand nichts. Jetzt zahlt JEDE genommene Hand.
- Punkte können astronomisch werden (10^100); die Einzahlung muß trotzdem begrenzt bleiben.

## 2. Regeln (vom Spieler entschieden)
1. **Name**: im UI „Gems“ (das Gem, die Gems). „Kristall/Kristalle“ ist im UI tot. Im Code `Pot.gems`, `gem…`; `crystal…` stirbt.
2. **Einzahlung je genommener Hand** (nie aus Balken, nie aus Fumble-Rückbau):
   ```
   r     = Punkte der Hand / Ziel der Runde      (normale Runde: Blind; Boss-Runde: Boss-Ziel)
   wert  = 100 · log10(1 + k · r)                k = GEM_K = 4 (Hände je Runde)
   gems  = max(GEM_MIN, round(wert · Faktor · (1 + Inkrement) · Boss-Gewicht · Zufall(0,9…1,1)))
   ```
   Ein Viertel des Blinds (der Handanteil) = 30, der ganze Blind ≈ 70, 10× Blind ≈ 161; r wird vor dem log auf höchstens 1e300 geklemmt (INF-fest). `gems` ist ein WERT, kein Stückzahl.
3. **Stückelung 2-5-10** in drei Größen; Farbe = Ziffer, Größe = Zehnerstufe:

   | Größe | weiß | saphir | gold (Mult) | pink (Krit) | prismatisch |
   |---|---|---|---|---|---|
   | klein | 1 | 2 | 5 | 10 | |
   | mittel | | 20 | 50 | 100 | |
   | groß | | 200 | 500 | 1000 | 5000 |

   Weiß hat einen leichten Regenbogen-Schimmer; prismatisch = voller Regenbogen (der weiße Schimmer ganz aufgedreht). Der 5000er fällt NIE aus einer Hand, er entsteht nur durch Verschmelzen (Regel 6).
4. **Verteilung der Stücke 94/5/1** (klein/mittel/groß).
5. **Schliff**: jedes Gem jeder Farbe und Größe ist zufällig einer von drei Schliffen, jeder mit eigenem Shader, getönt mit seiner Farbe (Vorlage: `tools/godot_gem_probe.gd`, Bilder `E:/Generated Images/Fumble/gem_designs_2026-12-20/gems_mix*.png`):
   - A Brillant „Feuer“: je Facette ein fester Regenbogen-Blitz;
   - B Quarzspitze „Opal-Film“: Regenbogen nach Blickwinkel an den Kanten;
   - C Rosenschliff „Mondstein“: milchig, kühles Randleuchten.
   Je Gem leichte Abweichung in Ton, Helligkeit, warm/kühl und Größe (±10 %).
6. **Etwa 10.000 kleine Gems** müssen liegen können (`GEM_CAP`). Darüber verschmelzen die kleinsten zu größeren (wertgleich).

## 3. Meine Festlegungen
- **Stücke aus einem Wert** (`Pot.split(value, rng)`, rein, Summe EXAKT = value): solange Rest > 0, zieht jedes Stück seine Größe 94/5/1, dann seine Farbe in der Größe (klein 70/18/8/4, mittel und groß 70/22/8) `[U]`; ein Stück darf höchstens max(1, value / 5) wert sein und nie mehr als der Rest, sonst fällt es auf die nächstkleinere erlaubte Stufe. So bringt eine 104er-Hand ~30–40 Stücke, nie einen einzelnen 100er.
- **Verschmelzen** (`Pot.fuse()`): liegen mehr als `GEM_CAP` Stücke, tauscht der Topf von unten nach oben wertgleich (2×1→2, 5×2→10, 2×5→10, 2×10→20, 5×20→100, 2×50→100, 2×100→200, 5×200→1000, 2×500→1000, 5×1000→5000), bis er unter der Grenze liegt. Wert bleibt exakt.
- **Fumble** (`shatter`): je Stück zufällig, wie bisher; der Anteil gilt für die STÜCKE.
- **Nehmen**: der Rest (Wert samt Bonus minus Ausgabe) wird neu gestückelt (`split`, ohne 5000er); Faktor ×1 wie bisher.
- **Archiv** (`pot_growth`): wächst um den Anteil des WERTS, neu gestückelt.
- **Boss-Einzahlung**: `BOSS_POT_GEMS + BOSS_POT_GEMS_STEP × Aufschübe` (150 + 50) `[U]` × Faktor × (1 + Inkrement), ohne Zufall: die Boss-Karte zeigt den genauen Wert statt einer Spanne.
- **Boss-Gewicht**: Hände der Boss-Runde zahlen × `BOSS_OVERCHARGE_WEIGHT` (2).
- **Nehmen mit der Wurzel** (vom Spieler vorgegeben: 1k ≈ $20, 10k ≈ $60, 100k ≈ $200): die Bündel kaufen nicht den Wert W, sondern `Pot.take_budget(W)` = `20 · POINTS_PER_DOLLAR · √(W / 1000)` Wert-Punkte, nie mehr als W (1k → $20, 10k → $63, 100k → $200). Der Topf leert sich ganz bis auf den ungenutzten Rest des Budgets.
- **Hauptgewinn** (vom Spieler gewünscht): statt EINER Seele so viele legendäre Seelen und Charms im Wechsel, wie das Budget trägt (keine doppelt, Charms nur in freie Projektoren), Rest Geld.
- **Preise ×4** `[U]`: eine Runde bringt etwa viermal so viel Wert wie bisher; `PotBundle.POINTS_PER_DOLLAR` 3 → 12, `ENERGY_POINTS` 6 → 24 (alle anderen Preise hängen daran).
- **Balken** bleiben für Geld, Energie und Überflieger (`pay_overcharge` ohne Topf); der Topf hört nur noch auf `pay_hand_gems`.
- **Anzeigen**: die Zählleiste zeigt Faktor und Wert wie bisher (Wert kann jetzt fünfstellig werden: Rollen prüfen). Spannen der nächsten Einzahlung (`range_for`, `next_range`) entfallen.
- **Farben**: Saphir ist ein tiefes Blau, deutlich dunkler als die Ansage (`RigTable.CALL_COLOR` #4d8dff) und weit weg vom Basis-Cyan; als eigene Konstante bei `PotReadoutView.tint` und in der Farb-Regel der CLAUDE.md benannt.

## 4. Körper
- **Größen** `[U]`: klein 0,72, mittel 1,35, groß 2,5, prismatisch 3,4 (vom Spieler zweimal um 50 % vergrößert) (Länge eines Schliffs; Meshes in Einheitsgröße, Größe in den Hüllen-Punkten bzw. der Instanz-Transform).
- **Physik nur im Flug**: ein Gem ist `RigidBody3D`, solange es fällt und rollt (höchstens `ACTIVE_CAP` ≈ 200 zugleich). Liegt es, wird es dort, wo die Physik es ließ, in ein MultiMesh GEBACKEN (je Schliff eines, Farbe/Abweichung in den Instanz-Custom-Daten) und verliert seinen Körper. Neue Gems landen auf einem Höhenfeld des Haufens (`HeightMapShape3D`, hebt sich, wo gebacken wird), nicht auf tausenden Kollidern.
- **Große Belege**: mehr als ein paar hundert Stücke rollen nicht alle einzeln; die ersten `DROP_STREAM_MAX` fallen aus dem Einlauf, der Rest wächst ohne Physik auf den Haufen (Endzustand zuerst, ein Klick springt ans Ende).
- **Abfluß, Verschmelzen, Haufen** bleiben als Zeremonien; mit tausenden Stücken wird nur eine begrenzte Zahl einzeln bewegt, der Rest verschwindet bzw. erscheint gebündelt. Zielrechner: GTX 750 Ti, `gl_compatibility`.
- Tests (`physical = false`): jedes Gem fährt an seinen Platz der Lage wie bisher.

## 5. Was an den alten Regeln hing
| Ding | neu |
|---|---|
| `Pot.TIERS` plain/rare/jackpot, `VALUE`, `DRAW_CHANCE` 88/10/2 | Stückelungen `DENOMS`, Größe 94/5/1, Farbe je Größe |
| `deposit(number, …)` je Balken, `ROLL_MIN…MAX`, `amount_for`, `range_for` | `deposit_value(value, rng)`; `GameRun.pay_hand_gems` |
| `add_drawn(count)` | `add_value(value)` |
| `KIND_CAP`, `shown_for`, `TIER_SPREAD`, `TIER_SCALE`, `gem_mesh` | alle Gems sichtbar bis `GEM_CAP`, drei Schliffe |
| Charms/Expansions/Patches, die Kristalle ZÄHLEN | einzeln prüfen: meint es Menge → Stücke, meint es Lohn → Wert |
| Lexikon „Kristalle“, Beschreibungen | „Gems“ |
