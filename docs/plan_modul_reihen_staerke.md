# Plan: Modul-Stärke nach Reihe, Stufen I bis V

Stand 2026-12-29, gebaut; Balance ungespielt. Ersetzt die Stufen-Werte und `MAX_LEVEL` 3 aus `plan_kombi_reihen.md` (§B1); Reihen,
Steckplätze, Verschmelzen und Umstecken bleiben.

**[E]** vom Spieler entschieden · **[V]** Vorschlag, offen für Einspruch · **[U]** geschätzte Zahl, ungemessen.

## Ziel
Dasselbe Modul zahlt in einer selteneren Reihe mehr: der Anreiz, größere und seltenere Kombinationen zu bauen.

## 1. Regeln
- **[E]** Die REIHE vervielfacht die Wirkung ihrer Module: Reihe 1 (unten) ×1, Reihe 2 ×2, Reihe 3 ×3, Reihe 4 (oben) ×4.
- **[E]** Zwei gleiche Module gleicher Stufe verschmelzen bis Stufe V (bisher III).
- **[E]** Die Stufen wachsen etwa wie der Vorwiderstand in Reihe 1: 4, 6, 10, 16, 25 (×1 / 1,5 / 2,5 / 4 / 6,25).
- **[V]** Verschmelzen ist damit ein Tausch: zwei Module der Stufe I zahlen zusammen mehr als eines der Stufe II (8 gegen 6), kosten aber
  zwei Plätze. Es lohnt, sobald die Reihe voll ist. Die Auskunft zeigt vor dem Verschmelzen beide Zahlen.
- **[V]** Schwarzmarkt-Module behalten keine Stufen, folgen aber der Reihe. Bei ×-Modulen vervielfacht sie nur den Zuschlag:
  ×1,5 ist „+50 %“, in Reihe 4 also +200 % = ×3.
- **[V]** Ausnahme Kopplung: die Reihe ändert sie nicht, sie verdoppelt schon, was die Reihe verstärkt hat.
- **[V]** Gesammelte Stände (Zählwerk, Schwingkreis) reisen beim Umstecken unverändert mit; die Reihe bestimmt nur das WACHSTUM.
- Umstecken bleibt während der Etappe gesperrt, eine Reihe ist also eine Festlegung.

## 2. Laden-Module [U]
Jede Zelle: Reihe 1 / 2 / 3 / 4. Die Werte der Reihe 1 sind die Tabellen im Code, der Rest ist gerechnet.

| Modul | I | II | III | IV | V |
|---|---|---|---|---|---|
| Vorwiderstand: Punkte je Kombinationswürfel und Auslösung | 4 / 8 / 12 / 16 | 6 / 12 / 18 / 24 | 10 / 20 / 30 / 40 | 16 / 32 / 48 / 64 | 25 / 50 / 75 / 100 |
| Lötpunkt: Mult je Kombinationswürfel und Auslösung | 1 / 2 / 3 / 4 | 1,5 / 3 / 4,5 / 6 | 2,5 / 5 / 7,5 / 10 | 4 / 8 / 12 / 16 | 6 / 12 / 18 / 24 |
| Anlasser: Mult je Kombinationswürfel, nur erste Hand | 2 / 4 / 6 / 8 | 3 / 6 / 9 / 12 | 5 / 10 / 15 / 20 | 8 / 16 / 24 / 32 | 12 / 24 / 36 / 48 |
| Reihenklemme: Punkte je Modul der Reihe | 5 / 10 / 15 / 20 | 8 / 16 / 24 / 32 | 12 / 24 / 36 / 48 | 20 / 40 / 60 / 80 | 30 / 60 / 90 / 120 |
| Reihenklemme: dazu Mult je Modul der Reihe | 2 / 4 / 6 / 8 | 3 / 6 / 9 / 12 | 5 / 10 / 15 / 20 | 8 / 16 / 24 / 32 | 12 / 24 / 36 / 48 |
| Zählwerk: Wachstum in Mult je Wertung (beginnt bei +1) | 1 / 2 / 3 / 4 | 2 / 4 / 6 / 8 | 3 / 6 / 9 / 12 | 4 / 8 / 12 / 16 | 6 / 12 / 18 / 24 |
| Münzprüfer: $ je Wertung | 2 / 4 / 6 / 8 | 3 / 6 / 9 / 12 | 5 / 10 / 15 / 20 | 8 / 16 / 24 / 32 | 12 / 24 / 36 / 48 |
| Stromabnehmer: ⚡ je Wertung | 1 / 2 / 3 / 4 | 2 / 4 / 6 / 8 | 3 / 6 / 9 / 12 | 4 / 8 / 12 / 16 | 5 / 10 / 15 / 20 |
| Relais: Auslösungen des ersten Würfels | 1 / 2 / 3 / 4 | 2 / 4 / 6 / 8 | 3 / 6 / 9 / 12 | 4 / 8 / 12 / 16 | 5 / 10 / 15 / 20 |
| Endstufe: Auslösungen des letzten Würfels | 1 / 2 / 3 / 4 | 2 / 4 / 6 / 8 | 3 / 6 / 9 / 12 | 4 / 8 / 12 / 16 | 5 / 10 / 15 / 20 |
| Nebenschluss: Würfel außerhalb zählen, dazu Auslösungen | 0 | 1 / 2 / 3 / 4 | 2 / 4 / 6 / 8 | 3 / 6 / 9 / 12 | 4 / 8 / 12 / 16 |

Auslösungen und ⚡ gibt es nur ganz, darum wachsen sie um 1 je Stufe statt nach der Kurve.

## 3. Schwarzmarkt-Module [U]

| Modul | Reihe 1 | Reihe 2 | Reihe 3 | Reihe 4 |
|---|---|---|---|---|
| Verstärkerröhre | ×1,5 | ×2 | ×2,5 | ×3 |
| Hochspannungsröhre | ×3 | ×5 | ×7 | ×9 |
| Nachbrenner (erste Hand nach einem Fumble) | ×2 | ×3 | ×4 | ×5 |
| Schwingkreis (beginnt bei ×1,1), Wachstum je Wertung | +0,1 | +0,2 | +0,3 | +0,4 |
| Parallelschaltung (kostet 1 ⚡), Auslösungen je Kombinationswürfel | 1 | 2 | 3 | 4 |
| Kopplung | zählt jedes andere Modul einmal mehr | ebenso | ebenso | ebenso |

## 4. Anzeige [V]
- Jede Reihe trägt ihren Faktor (×1 bis ×4) am Gehäuse.
- Ein gestecktes Modul zeigt auf dem Deckel und in der Auskunft den Wert SEINER Reihe; über einer anderen Reihe gehalten zeigt es deren Wert.
- Ungesteckt (Laden, Paket, Beute) zeigt es den Wert der Reihe 1, der Text nennt alle vier.

### Das Aussehen der Stufen [E] (Entwurf F1, aus neun Fassungen)
- Fünf Paare geknickter Pins, je Stufe leuchtet eines mehr, von unten an. Die dunklen behalten ihre Farbe (Energie 0,3).
- Pins, Rahmen und Zeichen in der Farbe der SELTENHEIT; der Wert behält die seiner Wirkung. Die Lampe der Seltenheit entfällt.
- Der Rahmen ist immer ein Quadrat, im Schwarzmarkt ein Dreieck (dort leuchten alle Pins); nur Stufe V bewegt sich.
- Verworfen: Form je Stufe, Pins in Wirkungsfarbe, Leuchtröhren (F2), Klingen mit Lichtader (F3).
- Bilder: `E:/Generated Images/Fumble/modul_stufen_2026-12-29/` (`spiel_*` = gebaut).

## 5. Umsetzung
- `ComboRows.factor_of(row)` ist die EINE Quelle des Faktors, `ComboPart.VALUES` die der Zahlen; Texte und Deckel setzen sie ein.
- Was addiert, zählt factor-mal in der Wirk-Liste (`ComboPartEffects.merged_chip`); so bleiben Wertung, Schrittliste und Nehmen von selbst gleich.
  Die ×-Module, Wachstum und Geld bekommen den Faktor als Argument.
- Test `test_combo_row_strength.gd`: jedes Modul, jede Stufe, jede Reihe, auch gekoppelt.

## 6. Offen
1. **Balance** ist ungespielt. Reihe 1 verliert bei II und III gegen heute (Vorwiderstand III: 20 → 10), Reihe 4 gewinnt; ob die Balken
   teurer werden müssen, zeigt das Spielen.
2. **Stufe V braucht 16 Module der Stufe I** (IV 8, III 4) und kommt im normalen Lauf kaum vor.
3. **Größte Ausreißer:** Relais und Endstufe V in Reihe 4 (+20 Auslösungen), Hochspannungsröhren in Reihe 4 (zwei geben ×81),
   Reihenklemme V in voller Reihe 4 (+600 Punkte und +240 Mult je Klemme).
