# Der Topf wird nur nach dem Boss genommen

Stand 2026-12-19. Ersetzt in `plan_topf_kristalle.md` alles zur Entscheidung NEHMEN / STEHEN LASSEN.

## Warum
AUFSCHIEBEN hob bisher nur den Lohn des Bosses; der Topf wurde ohnehin nach jeder Runde entschieden.
Jetzt ist der Topf der Einsatz der ganzen Etappe: jede Runde füllt ihn, jeder Fumble kostet ihn, und
erst der Boss-Sieg zahlt ihn. Eine aufgeschobene Runde heißt: noch einmal füllen, bei vollem Risiko.

## Regeln
- **Genommen wird nur nach einem Boss-Sieg**, von selbst und ganz: je Sorte die ganzen Stücke
  (`Pot.PRICE`), der Rest bleibt liegen, der Faktor fällt auf ×1. Keine Karte, keine Wahl.
- **Der Faktor steigt mit jeder geschafften normalen Runde um 0,5**, bis ×3 (`Pot.MAX_KEEPS`).
  Runde 1 der Etappe zahlt also mit ×1 ein, Runde 4 mit ×2,5, die Boss-Runde mit ×3.
- **Fumble** unverändert: halbe Kristalle, Faktor −1,0, nie unter ×1.
- **Verlorener Boss** beendet den Lauf, der Topf verfällt mit ihm. Nach dem letzten Boss ist der Lauf
  gewonnen, der Topf wird nicht mehr genommen.

## Backup-Patches
- Wartungsvertrag: zahlt je geschaffter normaler Runde (vorher: fürs Stehenlassen).
- Freigabe, Inkrement, Redundanz, Archiv, Snapshot: unverändert.
- Cold Storage: nur noch „Fumbles zerstören keine Kristalle, der Faktor fällt auf ×1“; seine Sperre
  ist jetzt die Grundregel.
- Live-System: der Topf wird auch nach dem Boss nicht genommen und zur neuen Etappe geleert.

## Code
- `GameRun.raise_pot()` (einmal je geschaffter normaler Runde) ersetzt `open_pot_decision` und
  `keep_pot`. `grant_boss_reward` setzt `pot_payout_pending`; `take_pot` bucht nur dann.
  `advance_round` nimmt einen noch offenen Topf selbst, damit nichts verfällt.
- `scene_root`: `_pot_payout_hold` fährt nach dem Boss-Sieg an die Grube und zeigt das Nehmen; nach
  normalen Runden pulst nur der Faktor. `PotDecisionView` entfällt.

## Offen, ungemessen
- Energie und Ware kommen aus dem Topf nur noch einmal je Etappe; der Schwarzmarkt lebt dazwischen
  von anderen Quellen.
- Eine Auszahlung je Etappe bei bis zu ×3 verschiebt die Wirtschaft. `Pot.PRICE` und `DRAW_CHANCE`
  sind nicht neu vermessen.
