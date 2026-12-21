# Plan: Deals beim Aufschieben statt Faktor

Stand 2026-12-21: gebaut. Vom Spieler entschieden: der Faktor des Topfs stirbt ganz; beim Boss-Angebot tragen NUR die Aufschub-Wahlen Deals, ANNEHMEN bleibt wie es ist. Die Vorschläge sind so angenommen, wie sie stehen (UI-Wörter „Vorschuß“ und „Hebel“, Preise × 0,7). `[U]` = geschätzt, ungemessen (der Simulator läuft nur auf Ansage).

## 1. Warum
- Der Faktor stieg von selbst (+0,5 je geschaffter normaler Runde bis ×3) — eine Zahl, keine Entscheidung.
- Ein Deal macht daraus eine Wahl am Boss-Angebot: sicher (Gems sofort) gegen riskant (Gems dieser Runde vervielfacht, verloren beim Fumble).

## 2. Regeln (entschieden)
1. **Faktor tot**: kein `Pot.keeps`, kein `factor()`, kein Heben je Runde, kein Fall beim Fumble oder Nehmen. Die Einzahlung je Hand ist `Pot.hand_value × (1 + Inkrement) × Boss-Gewicht × Deal-Hebel × Zufall`.
2. **ANNEHMEN unverändert**: Boss-Runde, Boss-Einzahlung, Topf nehmen.
3. **AUFSCHIEBEN trägt Deals**: das Angebot zeigt statt einer Aufschub-Taste mehrere, jede mit ihrem Deal. Eine Wahl bucht Aufschub UND Deal atomar.

## 3. Vorschläge
- **Zwei Deals je Angebot, immer einer von jeder Art** (`DEAL_OFFER_COUNT = 2`), damit die Wahl klar sicher-gegen-riskant ist:
  - **Vorschuß** (UI-Wort offen): +N Gems sofort in den Topf, gebucht bei der Wahl, rollen wie eine Hand-Einzahlung ein. N = `DEAL_GEMS_BASE + DEAL_GEMS_STEP × postponed`, ±10 % Zufall, × (1 + Inkrement). Start `[U]` 400 + 200 je früherem Aufschub (eine Runde am Blind bringt etwa 250).
  - **Hebel** (UI-Wort offen): jede Hand der aufgeschobenen Runde zahlt × M Gems. M = `DEAL_MULT_BASE + postponed` `[U]`: ×3, ×4, ×5 … Gilt nur diese eine Runde (`round_gem_mult`, beim Rundenbeginn auf 1).
- **Boss-Einzahlung**: `BOSS_POT_GEMS` bleibt, `BOSS_POT_GEMS_STEP` stirbt — das Aufschieben belohnt jetzt der Deal. Ohne Faktor: `BOSS_POT_GEMS × (1 + Inkrement)`.
- **Zählleiste** (`PotCounterBody`): der Faktor-Platz zeigt den Hebel der laufenden Runde (`×3`, sonst leer), weiß wie bisher. Der Wert bleibt.
- **Fumble**: nur noch die Hälfte der Gems (`pot_loss`) und je Stück Beute dieselbe Chance. In der Hebel-Runde gibt es keine Sonderregel — das Risiko ist, daß die Runde weniger einbringt.
- **Gesamtmenge**: ohne Faktor fehlen je Etappe grob 40 % der Gems `[U]`. Ausgleich offen: entweder Hebel-Werte höher, `GEM_SCALE` hoch, oder `PotPrize.PRICES` runter. Vorschlag: `PotPrize.PRICES` × 0,7 `[U]`.

## 4. Expansions und Patches, die am Faktor hängen
| Was | heute | Vorschlag |
|---|---|---|
| Backup (Expansion) | „…senkt den Faktor nicht“ | Satz fällt weg; Wirkung bleibt (ein Viertel Gem-Verlust). |
| Freigabe (`RELEASE`) | +Mult je halbem Schritt Faktor | +{v} Mult je Aufschub dieser Etappe (`postponed`); Werte [1, 2, 3, 5, 7] `[U]`. |
| Cold Storage (Firmware) | kein Verlust, Faktor fällt auf ×1 | kein Verlust an Gems und Beute; dafür bietet AUFSCHIEBEN nur noch den Vorschuß. |
| Wartungsvertrag (`keep_income`) | Geld je geschaffter Runde | bleibt; nur `raise_pot` → `round_cleared_income` umbenannt. |
| Rollback-Text | „Punkte, Gems und Faktor bleiben“ | „Punkte und Gems bleiben“. |
| Live-System (`pot_clears_on_leg`) | leert Gems und keeps | leert nur die Gems. |
`Modellgröße` („Treffer: Faktor +v“) meint den Prognose-Faktor und bleibt.

## 5. Betroffene Stellen
- `core/pot.gd`: `keeps`, `KEEP_GAIN`, `MAX_KEEPS`, `factor()`, `factor_of`, `lower`, `keep` raus.
- `core/game_run.gd`: `raise_pot`, `hand_gem_gain`, `boss_pot_value`, `take_pot`, `book_fumble`, `leg_state` (Deals statt `postponed_gems`), `postpone_boss(deal_index)`, Deal-Würfelung in `_roll_boss_offer`, `pot_state`, Rig-Fakten `keeps` → `postponed`.
- `core/expansion_rig.gd`, `data/expansion.gd`, `data/patch.gd`: Tabelle oben.
- `core/round_engine.gd`: Rundenende ohne Faktor, `postpone_boss(deal)`.
- `ui/boss_offer_view.gd`: zwei Aufschub-Tasten mit Deal-Zeile; Signal `postponed(deal_index)`.
- `scene_root.gd`: Boss-Wahl mit Deal, `_play_pot_raise` stirbt bzw. wird zum Vorschuß-Einlauf; Hebel an die Zählleiste.
- `table/pot_counter_body.gd`, `table/pot_floor_body.gd` (weißer Faktor-Puls), `ui/pot_readout_view.gd`.
- `ui/lexikon.gd`: Eintrag FAKTOR raus, Fumble/Topf/Nehmen umschreiben, neuer Eintrag für den Deal.
- `tools/sim/` (`sim_run`, `sim_ban`, `sim_bot_gierig`): auf Deal-Wahl umstellen, nicht laufen lassen.
- CLAUDE.md (Wurzel: Farben „der Topf weiß (Faktor)“, Überladung und Topf, Fumble, Wörter-Tabelle), `scripts/core/CLAUDE.md`, `scripts/table/CLAUDE.md`, `scripts/ui/CLAUDE.md`.
- Tests: vor allem `test_pot`, `test_expansion_run`, `test_expansion_rig`, `test_fumble_booking`, `test_round_engine`, `test_boss_offer_view`, `test_side_bet_counter`.

## 6. Offen
- Alle `[U]`-Zahlen (Deal-Werte, Freigabe, Preise × 0,7) sind ungemessen; der Simulator ist auf die Deal-Wahl umgestellt (`pick_deal`, Politik `deal=advance|lever`), aber nicht gelaufen.
