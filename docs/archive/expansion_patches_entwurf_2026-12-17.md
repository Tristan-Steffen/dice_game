# Erster Entwurf der Patches und Firmware (überholt, Ideen-Vorrat)

Gehört zu `docs/plan_apparate_und_topf.md`. Kompressor, Cache und Dual-Core sind gestrichen.

### Die Liste [V]

**[E]** Jede Expansion hat mindestens fünf verschiedene Patches, jeden davon in fünf Seltenheiten: Normal,
Ungewöhnlich, Selten, Episch, Legendär. Höhere Seltenheit heißt stärkere Wirkung. Dazu kommen ein bis zwei
Verbesserungen, die es NUR legendär gibt und die das Verhalten der Expansion grundlegend ändern.

**[V]** Diese heißen **Firmware**: ein Patch verstärkt die Regel, eine Firmware schreibt sie um.

Regeln der Plätze [V]:
- Sechs Patches statt fünf: mit genau fünf Patches auf fünf Plätzen sähe jede volle Expansion gleich aus.
- Derselbe Patch steckt nie zweimal. Kommt er in höherer Seltenheit, ersetzt er den schwächeren an dessen Platz;
  schwächere als der eingebaute werden nicht mehr angeboten.
- Eine Firmware belegt einen der fünf Plätze, höchstens eine je Expansion.
- Verweist ein Patch auf etwas, das die Firmware abschafft, wird er nicht mehr angeboten; steckt er schon, sagt
  die Wahl der Firmware es vorher an.

Woher sie kommen [V]:
- Patches fallen nur für Expansions, die stehen. Je höher die Topf-Stufe und je öfter der Boss aufgeschoben ist,
  desto höher die Seltenheit.
- Boss 4 bietet je eigener Expansion eine Firmware an, der Spieler nimmt EINE. Sonst liegt Firmware nur auf der
  höchsten Topf-Stufe.

Wahl einer Expansion: 1 aus 3, nie eine, die schon steht. Shader und Prognose schließen einander aus (ohne
Kombinationen gibt es nichts anzusagen).

**[?]** Farben: Grün für „Ungewöhnlich“ und Violett für „Episch“ wären üblich, sind hier aber Geld und Energie.
Die Kachel zeigt die Stufe darum auch mit ein bis fünf Punkten.

Alle Zahlen sind ungeeicht. „Aufwand“ schätzt den Eingriff in den heutigen Code. Die Charms Galgenhumor (nach einem
Fumble Krit ×4) und Standuhr (Fumble verdoppelt die Rundenpunkte) spielen dem Rollback zu und brauchen neue Zahlen;
die Standuhr hebt die Halbierung sogar auf.

#### Rollback
**Regel:** Was ein Fumble an Punkten kostet, wird gespeichert. Die nächste genommene Hand zahlt es DOPPELT zurück.

*Körper: offene Festplatte in Petrol, eine Scheibe und ein Arm aus Kupfer. Aufwand: klein.*

| Patch | Wirkung | Normal | Ungewöhnlich | Selten | Episch | Legendär |
|---|---|---|---|---|---|---|
| Skalierung | Rückzahlung zusätzlich | +25 % | +50 % | +75 % | +100 % | +150 % |
| Autosave | Auch die gefumblete Hand wird gespeichert: Anteil dessen, was sie vor dem Neuwurf wert war | 10 % | 20 % | 30 % | 45 % | 60 % |
| Papierkorb | Anteil des verlorenen Topfs, den die nächste genommene Hand zurückbringt | 10 % | 20 % | 30 % | 45 % | 60 % |
| Crashdump | Mult je Fumble, für den Rest der Runde | +2 | +4 | +6 | +9 | +14 |
| Checkpoint | Sichere Neuwürfe in der Hand nach einem Fumble | 1 | 2 | 3 | 4 | alle |
| Journal | Anteil einer nicht eingelösten Speicherung, der in die nächste Runde geht | 20 % | 35 % | 50 % | 75 % | 100 % |

- **Firmware Endlosschleife:** Die Speicherung leert sich nicht mehr: JEDE weitere Hand der Runde zahlt sie einmal zurück, statt einer Hand doppelt.
- **Firmware Force Quit:** Einmal je Runde darfst du eine Hand absichtlich fumblen. Das kostet ALLE Punkte statt der Hälfte, zahlt aber dreifach zurück.

#### Backup
**Regel:** Einmal je Runde sicherst du den Topf, ohne aufzuhören. Was gesichert ist, geht nicht mehr verloren. Der offene Topf füllt sich mit der NÄCHSTEN Stufe weiter, nicht wieder von vorn.

*Körper: kleiner Netzwerkspeicher mit zwei orangen Einschüben. Aufwand: klein.*

| Patch | Wirkung | Normal | Ungewöhnlich | Selten | Episch | Legendär |
|---|---|---|---|---|---|---|
| Zweitkopie | Geld und Energie im gesicherten Topf | +10 % | +20 % | +30 % | +45 % | +65 % |
| Redundanz | Anteil des offenen Topfs, der einen Fumble nach dem Sichern übersteht | 10 % | 20 % | 30 % | 45 % | 60 % |
| Inkrement | Geld je genommener Hand nach dem Sichern | $2 | $3 | $4 | $6 | $9 |
| Freigabe | Mult für jede Hand nach dem Sichern | +3 | +5 | +8 | +12 | +20 |
| Archiv | Läßt du das Gesicherte bis zur nächsten Runde liegen, wachsen Geld und Energie darin um | 10 % | 15 % | 20 % | 30 % | 50 % |
| Spiegelserver | Anteil von Geld und Energie im Gesicherten, der zusätzlich in den Boss-Topf geht | 10 % | 15 % | 20 % | 30 % | 50 % |

- **Firmware RAID:** Jede gefüllte Topf-Stufe sichert sich selbst. Dafür enthält jede Stufe ein Viertel weniger Geld und Energie.
- **Firmware Image:** Das Backup sichert keinen Topf mehr, sondern eine HAND: Eine genommene Hand deiner Wahl zählt in der nächsten Runde noch einmal, bevor du wirfst.

#### Bootloader
**Regel:** Die erste genommene Hand der Runde bringt keine Punkte. Ihr Mult kommt zu jeder weiteren Hand der Runde dazu.

*Körper: BIOS-Baustein mit blauem Aufkleber im cremefarbenen Sockel. Aufwand: klein.*

| Patch | Wirkung | Normal | Ungewöhnlich | Selten | Episch | Legendär |
|---|---|---|---|---|---|---|
| Schnellstart | Anteil der Punkte, den die erste Hand doch bringt | 10 % | 20 % | 30 % | 45 % | 65 % |
| Taktrate | Der Zuschlag wächst nach jeder weiteren Hand um | +1 | +2 | +3 | +5 | +8 |
| Treiber | Anteil der BASIS der ersten Hand, der auch zu jeder weiteren kommt | 10 % | 20 % | 30 % | 45 % | 65 % |
| Signatur | Wiederholst du die Kombination der ersten Hand, zählt der Zuschlag | ×1,25 | ×1,5 | ×1,75 | ×2 | ×2,5 |
| Autostart | Anteil des Zuschlags, der in die nächste Runde mitgeht | 10 % | 15 % | 20 % | 30 % | 45 % |
| Standby | Geld je ungespieltem Block | $3 | $5 | $7 | $10 | $15 |

- **Firmware Dauerbetrieb:** Gestartet wird nur noch in der ersten Runde nach einem Boss. Der Zuschlag bleibt bis zum nächsten Boss stehen.
- **Firmware Shutdown:** Umgekehrt: Alle Hände sammeln nur Basis und Mult. Du bestimmst, welche die LETZTE ist; nur sie bringt Punkte, mit allem Gesammelten. Fumblest du sie, ist die Hälfte des Gesammelten weg.

#### Overflow
**Regel:** Du darfst auf Schulden kaufen, bis −$50. Je $10 Schulden steigt der Blind um 5 %, solange sie bestehen.

*Körper: Siebensegment-Anzeige mit dem Kontostand in Rot. Aufwand: klein.*

| Patch | Wirkung | Normal | Ungewöhnlich | Selten | Episch | Legendär |
|---|---|---|---|---|---|---|
| Adressraum | Zusätzlicher Schuldenrahmen | $10 | $20 | $35 | $50 | $80 |
| Toleranz | So viele Schulden heben den Blind nicht | $10 | $15 | $20 | $30 | $45 |
| Unterlauf | Mult je $10 Schulden | +1 | +2 | +3 | +4 | +6 |
| Garbage Collector | Jede geschaffte Runde tilgt | $2 | $4 | $6 | $9 | $14 |
| Rabattcode | Solange du Schulden hast, kostet das Regal weniger | 5 % | 10 % | 15 % | 20 % | 30 % |
| Auslagerung | Auch Energie darf unter null, bis | −1 | −2 | −3 | −4 | −6 |

- **Firmware Wraparound:** Triffst du deinen Schuldenrahmen GENAU, springt das Konto um: aus −$50 werden +$50. Einmal je Etappe.
- **Firmware Root-Zugriff:** Das Regal kostet kein Geld mehr. Stattdessen hebt jeder Kauf den Blind für den Rest des Laufs, um 3 % je $10 Preis.

#### Prognose
**Regel:** Vor dem ersten Wurf jeder Hand sagst du eine Kombination an. Nimmst du genau sie, zählt die Hand DREIFACH, sonst nur halb. Jede Kombination darfst du nur einmal je Runde ansagen.

*Körper: Kameramodul auf blauer Platine, violett vergütete Linse. Aufwand: mittel.*

| Patch | Wirkung | Normal | Ungewöhnlich | Selten | Episch | Legendär |
|---|---|---|---|---|---|---|
| Modellgröße | Faktor eines Treffers zusätzlich | +0,25 | +0,5 | +0,75 | +1 | +1,5 |
| Fehlertoleranz | So viel zählt eine Hand daneben | 60 % | 70 % | 80 % | 90 % | 100 % |
| Nachtraining | So viele Hände je Runde, in denen du die Ansage nach dem ersten Wurf noch ändern darfst | 1 | 2 | 3 | 4 | alle |
| Lernrate | Mult je Treffer in Folge | +2 | +3 | +5 | +8 | +12 |
| Ausreißer | Punkte je Rang, den die angesagte Kombination über dem Paar steht | +3 % | +6 % | +9 % | +13 % | +20 % |
| Belohnung | Geld je Treffer | $1 | $2 | $3 | $4 | $6 |

- **Firmware Autopilot:** Das Gerät sagt selbst an: Zu Rundenbeginn steht für jeden Block eine Kombination fest. Treffer zählen SECHSFACH, daneben zählt voll.
- **Firmware Determinismus:** Ein Treffer vervielfacht nichts mehr. Dafür drehst du in der nächsten Hand nach dem ersten Wurf drei Würfel auf eine Seite deiner Wahl.

#### Shader
**Regel:** Kombinationen zählen nicht mehr. Jeder liegende Würfel wertet, und der Mult kommt allein von oben liegenden Materialien: +3 je Material, das erste jeder Sorte zählt doppelt. Ein Neuwurf ist sicher, wenn er mehr Punkte bringt.

*Körper: weiße Grafikkarte mit zwei Lüftern. Aufwand: mittel.*

| Patch | Wirkung | Normal | Ungewöhnlich | Selten | Episch | Legendär |
|---|---|---|---|---|---|---|
| Sättigung | Mult je Material zusätzlich | +1 | +2 | +3 | +4 | +6 |
| Farbtiefe | Punkte je VERSCHIEDENEM Material | +5 % | +8 % | +12 % | +18 % | +25 % |
| Kontrast | Mult, wenn drei gleiche Materialien liegen | +8 | +12 | +18 | +26 | +40 |
| Grundierung | Mult je Würfel ohne Material | +0,5 | +1 | +1,5 | +2 | +3 |
| Glanz | Mult je veredelter Seite | +2 | +3 | +5 | +7 | +11 |
| Relief | So viel eines Materials zählt eine Rune | 20 % | 40 % | 60 % | 80 % | 100 % |

- **Firmware Raytracing:** Kombinationen zählen wieder mit, ihr Mult kommt dazu. Dafür zählt kein Material mehr doppelt.
- **Firmware Monochrom:** Du wählst EIN Material. Alle Materialien gelten als dieses, und jedes liegende multipliziert den Mult mit 1,3, statt zu addieren.

#### Kompressor
**Regel:** Nach jeder Runde darfst du einen Würfel in einen anderen desselben Blocks packen. Er verschwindet, der andere erbt seine Augen, Seite für Seite. Mindestens drei Würfel bleiben je Block.

*Körper: Prozessorkühler mit Kupferlamellen. Aufwand: mittel.*

| Patch | Wirkung | Normal | Ungewöhnlich | Selten | Episch | Legendär |
|---|---|---|---|---|---|---|
| Packrate | Augen, die jede erbende Seite zusätzlich bekommt | +1 | +2 | +3 | +4 | +6 |
| Verlustfrei | So viele Seiten geben auch ihr Material weiter | 1 | 2 | 3 | 4 | 6 |
| Kerndichte | Ein gepackter Würfel bringt mehr Basis | +20 % | +35 % | +50 % | +75 % | +120 % |
| Leerraum | Mult je fehlendem Würfel im Block | +3 | +5 | +8 | +12 | +18 |
| Restwert | Geld je gepacktem Würfel | $2 | $4 | $6 | $9 | $14 |
| Entpacken | So viele verschwundene Würfel kehren für die Boss-Runde zurück | 1 | 2 | 3 | 4 | 6 |

- **Firmware Singularität:** Ein Block darf bis auf EINEN Würfel schrumpfen. Allein zählt er als Sechserpasch.
- **Firmware ZIP-Bombe:** Er packt keine einzelnen Würfel mehr. Nach jedem Boss verschmilzt er zwei ganze Blöcke, Würfel für Würfel samt Materialien. Du hast einen Block weniger.

#### Cache
**Regel:** Am Ende jeder Hand hältst du einen Würfel mit seiner oberen Seite fest. Er ersetzt in der nächsten Hand nach dem ersten Wurf einen Würfel deiner Wahl.

*Körper: zwei blau eloxierte Speicherriegel. Aufwand: groß.*

| Patch | Wirkung | Normal | Ungewöhnlich | Selten | Episch | Legendär |
|---|---|---|---|---|---|---|
| Prefetch | Augen, die der gehaltene Würfel je Hand zulegt, bis Rundenende | +1 | +2 | +3 | +4 | +6 |
| Trefferrate | Mult, wenn der gehaltene Würfel in der Kombination liegt | +3 | +5 | +8 | +12 | +18 |
| Kohärenz | Mult je weiterem Würfel mit derselben Zahl | +2 | +3 | +5 | +8 | +12 |
| Verdrängung | Der ersetzte Würfel gibt einen Teil seiner Augen als Basis dazu | 50 % | 75 % | 100 % | 150 % | 250 % |
| Schreibzugriff | So oft je Runde darfst du den gehaltenen Würfel auf eine andere Seite drehen | 1 | 2 | 3 | 4 | 6 |
| Persistenz | So viele Rundenenden übersteht ein gehaltener Würfel | 1 | 2 | 3 | 4 | alle |

- **Firmware Schattenkopie:** Er hält keinen Würfel mehr, sondern seine KOPIE. Sie ersetzt niemanden und spielt als siebter Würfel in jeder Hand bis Rundenende.
- **Firmware L3-Cache:** Er hält drei Würfel statt einem. Dafür darfst du in einer Hand mit gehaltenen Würfeln nur einmal neu werfen.

#### Dual-Core
**Regel:** Zwei Blöcke fliegen zugleich. Du nimmst sechs der zwölf Würfel. Ein Fumble kostet beide Blöcke, der fünfte Block spielt allein.

*Körper: Prozessor ohne Deckel, zwei blanke Kerne auf grüner Platine. Aufwand: groß.*

| Patch | Wirkung | Normal | Ungewöhnlich | Selten | Episch | Legendär |
|---|---|---|---|---|---|---|
| Hyperthreading | Die übrigen sechs werten als zweite Hand, zu | 10 % | 20 % | 30 % | 45 % | 65 % |
| Restlast | Die übrigen Würfel geben einen Teil ihrer Augen als Basis dazu | 25 % | 50 % | 75 % | 100 % | 150 % |
| Paritätsbit | Mult je Paar gleicher Zahlen unter den übrigen | +3 | +5 | +8 | +12 | +18 |
| Fehlerkorrektur | So viele der zwölf Würfel kehren nach einem Fumble als eigener Block zurück | 2 | 3 | 4 | 5 | 6 |
| Lastausgleich | So viele gespielte Würfel verstärken den Block, der allein spielt | 1 | 2 | 3 | 4 | 6 |
| Abwärme | Geld je genommener Doppel-Hand | $1 | $2 | $3 | $5 | $8 |

- **Firmware Parallelbetrieb:** Du wählst nicht mehr: Beide Blöcke werten je ihre eigene Hand, und beide benutzen die SUMME ihrer Mults.
- **Firmware Quad-Core:** Vier Blöcke fliegen zugleich, einmal je Runde. Du nimmst nacheinander drei Hände zu sechs Würfeln; der fünfte Block fällt weg. Ein Fumble kostet alles, was noch liegt.

