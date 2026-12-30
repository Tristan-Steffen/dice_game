# Ausbau-Wege, Welle 1: die ersten 47 Charms (Obsidian-Seite 51)

Quelle sind die Kommentare des Nutzers auf Seite 51 (2026-12-30). Zahlen stehen in `ItemPath.CATALOG`, Regeln in `CharmEffects` bzw. `GameRun`.
Alle Zahlen sind ungespielt.

## Regel für den Meisterschritt
Er legt auf den letzten Ausbau DRAUF; er ersetzt ihn nur, wo dieselbe Zahl eine neue Formel bekommt. Kein Ausbau macht eine Hand schwächer:
wo die Formel des Nutzers darunter läge, gilt der vorige Wert als Mindestwert (Zwillingsring, Snake Eyes, Galgenhumor). Ausnahme auf Wunsch: die Echo-Kammer (erst +4, dann die ersten zwei +3) kann in seltenen
Händen mit einem sehr hohen ersten Würfel etwas verlieren.

## Entfernt
Anker, Einserkult, Wasserfall, Schornsteinfeger, Standuhr, Phönixfeder: samt Code, Tests, Texten und Modellen. Mit der Phönixfeder stirbt der
„bezahlte Fumble“ (`_paid_fumbles`, `PHOENIX_FEE`), mit dem Schornsteinfeger `MARK_FORGIVEN`, mit der Standuhr `PARKED_CHARMS`.

## Zahlen und Regeln (Grundwert | Ausbau 1 | 2 | 3 | Meister)
| Charm | Werte | Meister |
| --- | --- | --- |
| Pendel | +2/3/4/5 Mult je Neuwurf-Würfel, höchstens 12/18/24/30; −6 je Hand | ohne Grenze |
| Roter Knopf | 15/25/40/60 | schon ab 5 neu geworfenen Würfeln |
| Zigaretten, Bleistift, Fuchsschwanz, Zylinder, Silberdollar, Achterknoten | nur eine Stufe; Zigaretten jetzt 1 → 2 | die Verwandlung bleibt auf der Seite |
| Echo-Kammer | 1/2/3/4 | die ersten zwei Würfel +3 |
| Zwillingsring | ×(1+Paare) / ×Paare² (mind. ×2) | ×Paare³ (mind. ×2) |
| Straßenbesen | 15/25/40 | dazu Krit ×1,5 je Würfel, je Zündung |
| Kleinvieh | 5·2 / 10·3 / 18·5 / 30·8 | dazu Krit ×2 je Zündung |
| Gleichschliff | ab 6/5/4 gleichen Seiten | ab 2 gleichen Seiten je gleicher Seite +1 Auslösung (sechs gleiche: +6) |
| Beherit | ab 5/4/3 Würfeln | zweitniedrigste Augenzahl |
| Hochstapler | niedrigste ×1/2/3/5 Mult | dazu Krit ×niedrigste |
| Vorreiter | Augensumme ×1/2/3/4 | dazu die Augen ALLER Seiten der liegenden Würfel |
| Quadratur | ab 4/3 Würfeln Augen² | Augen³ |
| Sechserpack | 1/2/3 | 6 |
| Schutzgeld | +10/20/30, $3 je Seite | zahlt 10 % des Geldes (aufgerundet) einmal je Hand, jede gewertete Seite + Zahlung²; Klick auf die Diskette schaltet |
| Freigetränk | 30/60/100/160 | dazu +25 je Level der Mitte |
| Rampenlicht | 5·2 / 8·3 / 12·4 | zwei Kombinationen, jede einmal je Etappe |
| Vollzähler | 0/10/25 Basis je Würfel außerhalb der Kombination | dazu, was die Würfel früherer Hände der Etappe an Basis brachten |
| Schwungrad | 2/3/5 | Etappen löschen ihn nicht mehr, ein Fumble schon |
| Feierabendbier | ×4/6/8 | dazu Krit ×(1 + schon ausgespielte Blöcke), höchstens ×3 |
| Schiefer Turm | 8/16/28 | eine gerade Zahl erlaubt; alle ungerade: Krit ×2 |
| Snake Eyes | ×(n + 0/1/2/3) | ×n², mindestens ×(n+3) |
| Dreifacher Boden | ×3/5/7/10 | Kombination samt ihren Modulen löst 3-mal aus; Zählwerk, Münzprüfer und Stromabnehmer buchen dreimal (`combo_rounds`), Module an den Würfeln nicht |
| Zerbrochener Spiegel | 1/2/3/5 je Fumble | dazu Mult der Kombination ×1,5 je Fumble des Laufs |
| Scherbengericht | $2/3/5 je Würfel | dazu $10 je zerstörtem Stück Beute |
| Galgenhumor | ×4/6/8/10 | ×2 · 2^Fumbles des Laufs, mindestens ×10; weiter nur die erste Hand nach einem Fumble |
| Flickenteppich | 3/4/5 Ladungen | jede gewonnene Etappe +1 Ladung (bis voll) |
| Galgenfrist | Fumble füllt jeden Balken um 10/12/15 % der noch FEHLENDEN Punkte | 50 % |
| Schwarze Katze | −2/3/4 % je Fumble, höchstens 30/40/50 % | auch im Schwarzmarkt |

Unverändert: Hasenpfote, Hufeisen, Marienkäfer, Perlenkette, Regenbogenforelle, Hausjoker, Mehrfachstecker, Wasserwaage.

Kein Charm verkauft sich für mehr, als er gekostet hat (`purchase_charm`), sonst druckte die ausgebaute Katze mit der Rabattmarke Geld.
