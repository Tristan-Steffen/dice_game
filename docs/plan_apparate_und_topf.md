# Plan: EXPANSIONS, der TOPF und ein neuer Lauf

**GEBAUT** (Wellen 1–4, 2026-12-17/18; Bauplan `docs/plan_apparate_und_topf_bau.md`). Stand der Marken: **[E]**
entschieden (vom Spieler gesagt), **[V]** Vorschlag — alle [V] gelten wie gebaut; was der Plan offenließ (auch die [?]
zu viel Ware: Energie über dem Deckel wird Geld, Stempel warten in `store_waiting`), entschied der Bauplan in Abschnitt A.
Zahlen sind Vorschläge; gültig ist die Konstante im Code (`GameRun`, `Pot`, `ExpansionRig`, `Patch.CATALOG`), geeicht
vom Simulator.

Abweichungen vom Plan:
- Das Patch-Feld ist EIN Platz rechts der Charms im Regal (`SecretShopView.PATCHES`), nicht neben den Paket-Bahnen; sein hohes Schild nennt die Wirkung.
- Höchstens ZWEI Expansions (2026-12-18). Ihr Platz ist links und rechts der Wertung (`ExpansionFieldBody.flank`), nicht neben der Grube;
  die Grubenkamera zielt wieder mittig und zeigt beide, eine eigene Station gibt es nicht.
- Der Topf zeigt in der Grube nur seine Ware; Reihe, Inhalt, nächste Ware und AUSZAHLEN stehen im Hub (`PotPanelView`) an der Stelle des alten Punktestands.
- Nach der Hand fliegen die Würfel im Trage-Bogen auf ihre Sitze im Vorrat zurück (`_fly_dice_home`), statt im Tisch zu versinken.

## 1. Ziele [E]

- Je Runde nur eine kleine Wahl, kein Blick auf viele kommende Entscheidungen.
- Jeder Lauf spielt sich anders, weil Entscheidungen den Ablauf ändern, nicht nur Zahlen.
- Entscheidungen stapeln sich und wirken den ganzen Lauf.
- Der Spieler sieht und spürt, was er früher gewählt hat.
- Läufe fühlen sich unabhängig voneinander an. Vorbild: Dota 2 „Midway of Madness“ (starke
  Gegenstände, dazu Patches, die den Gegenstand verändern).
- Rundenzahl und Rundensystem sind frei; 30 Runden zu je 6 pro Akt sind keine Vorgabe.
- Der Fumble soll mehr Gewicht haben.

Warum die Leiterbahn das nicht leistet: 15 Knoten liegen offen aus; 24 von 38 angebotenen
Schaltungen sind „+X Mult/Basis für eine Kombination“; bis zu vier der fünf Wahlen verfallen
nach dem Boss, jeder Malus nach einer Runde.

## 2. Expansions

- **[E]** Eine Expansion verändert das Spiel gewaltig: sie ändert eine REGEL. Boni bleiben Sache der Charms.
- **[E]** Höchstens drei je Lauf. Sie kommen von den Bossen 1–3, gewählt NACH dem Sieg (Abschnitt 7).
- **[E]** Jede ist eine kleine Maschine am Rand der Grube mit **5 Steckplätzen** für Patches, ähnlich den
  Kombi-Chips mit ihren Modulen. Sind alle fünf voll, ersetzt ein neuer Patch einen alten; der alte ist verloren.
- **[E]** Patches kommen NUR aus dem Laden, aus einem eigenen Feld, das nichts anderes verkauft (Abschnitt 4).
- **[V]** Wahl 1 aus 3.
- **[V]** Gemeinsamer Sockel mit den Steckplätzen, darauf das eigene PC-Teil. Sie kommt per Hebebühne (Bewegungs-Gesetz: was der Tisch präsentiert, fährt von unten).

### Form und Platz

**[E] Die WABE.** Um einen sechseckigen Sockel mit der Maschine docken an fünf Seiten sechseckige
PATCH-KACHELN an; die sechste Seite hinten trägt den Anschluß, dort verdeckte die Maschine eine Kachel.
Entwurf: `tools/blender_apparat_wabe.py` → `E:/Generated Images/Fumble/apparat_wabe_2026-12-17/`.
Verworfen: Ring, Konsole, Turm, Fächer, Blüte (`tools/blender_apparat_variants.py`).

- **[V] Sockel** größer als die Kacheln (Inkreis 1,0 gegen 0,8 Welt) und fast doppelt so hoch, damit die
  Maschine das Auge führt.
- **[V] Kachel**, überall derselbe Körper: helles Zeichen = Wirkung, farbiger Rand und ein bis fünf Punkte =
  Seltenheit, damit sie auch ohne Farbe liest.
- **[V] Zustände**: geschlossener Deckel mit BOSS-Siegel → frisch (fünf leere Betten) → andocken
  (die Kachel legt sich am Sockelrand an und klappt herunter) → voll (alle fünf Zähler neben dem Namen leuchten).
  Feuert ein Patch, blitzen sein Zeichen und das Licht des Geräts.
- **[V] Tausch**: die alte Kachel klappt hoch und zerbricht, die neue klappt an ihre Stelle.
- **[V] Platz**: direkt rechts neben der Grube. Das Schaltfeld entfällt; die Nebenwetten rücken auf seinen
  Platz, die Expansions auf den der Nebenwetten. Das Feld der Wetten mißt 10,35 × 15,2 Welt: drei Waben mit rund 5 Welt
  Breite passen im Zickzack, Name und Zähler daneben. Beim Bau prüfen, ob sie von der GRUBEN-Station aus im Bild stehen.
- **[V]** Vor dem ersten Boss liegen dort drei geschlossene Deckel, einer je Expansion.

### Name und Erzählung [E]

Das Gerät heißt **Expansion**, sein Ausbau **Patch** (beide Worte gelten auch im Code). Eine Expansion ist Hardware,
die in den Tisch gesteckt wird und ihm neue Regeln gibt, wie eine Erweiterungskarte im PC; ein Patch verstärkt sie.
Mehrzahl: Expansions.

**[E] Bildsprache**: schlichte Körper, jeder ein PC-Teil, das es wirklich gibt, mit etwas Farbe.
Entwurf: `tools/blender_override_bodies.py` → `E:/Generated Images/Fumble/override_farbe_2026-12-17/`.
- **[V]** Die Farbe kommt aus dem WERKSTOFF (Platine, Kupfer, Eloxal, Lack), nie aus Leuchten. Jedes Teil hat eine
  Hauptfarbe, der Sockel bleibt dunkles Metall.
- **[V]** Dazu EIN kleines giftgrünes Betriebslicht (`#6cff00`); der Overflow zeigt statt dessen rote Ziffern, denn
  Schulden sind Verlust. Zu prüfen ist der Abstand zum Geldgrün (`CasinoStyle.MONEY`).
- **[V]** Keine Würfel, keine Ware, keine Hologramme auf dem Körper. Den Zustand zeigt das Licht (aus, an, blinkt),
  beim Overflow die Anzeige; alles Weitere steht im Tooltip.
- **[V]** Patch-Kacheln sind schwarz mit hellem Zeichen; Rand und Punkte zeigen die Seltenheit.
- **[?]** Das Orange des Backup liegt nah am Rand „legendär“.

### Die Grundregeln

Alle Zahlen sind ungeeicht. Der erste Patch-Entwurf liegt als Ideen-Vorrat in
`docs/archive/expansion_patches_entwurf_2026-12-17.md`.

| Expansion | Regel | Stand |
|---|---|---|
| Rollback | Der erste Fumble der Runde wird zurückgerollt: die Würfel liegen wieder wie VOR dem Neuwurf, Hand und Punkte sind gerettet. Der Topf halbiert sich trotzdem. | [E] |
| Backup | Ein Fumble halbiert den Topf nur, statt ihn zu leeren, und läßt die Reihe stehen. | [E] halbiert, Reihe [V] |
| Bootloader | Die erste genommene Hand bringt keine Punkte; ihr Mult kommt zu jeder weiteren Hand der Runde dazu. | [E] |
| Overflow | Schulden bis −$50. Zu jedem Rundenbeginn werden 20 % der Schulden erlassen. | [E] |
| Prognose | Zu RUNDENBEGINN eine Kombination ansagen, sie gilt für alle Hände der Runde. | [E], Faktor [V] |
| Shader | Jedes oben liegende Material läßt die genommene Kombination dauerhaft um +0,5 Mult und +4 Basis wachsen. | [E] |
| Hot-Swap (Arbeitsname) | Jeder Würfel, den der Spieler neu wirft, löst aus. | [E], Seite [V] |
| Runtime (Arbeitsname) | Jede Rune wirkt auch für den Würfel rechts daneben. | [E] |
| Rekursion (Arbeitsname) | Löst ein Würfel erneut aus, hat er 20 % Chance auf eine weitere Auslösung, ohne Obergrenze. | [E] |

**Rollback.** Der Spieler darf danach nehmen oder noch einmal neu werfen; der zweite Fumble zählt ganz. **[V]** Die Reihe
fällt auch beim zurückgerollten Fumble auf ×1; nur Backup hält sie, so bleiben beide verschieden. Anders als beim
Charm Schornsteinfeger (der erste Fumble wird verziehen, aber die NEUEN Würfel bleiben liegen) kommt die alte
Hand zurück. Beide nebeneinander sind zu ähnlich: der Charm braucht eine andere Wirkung [V].

**Backup.** Stehen bleibt der Topf jetzt für jeden (Abschnitt 3), Backup nimmt dem Fumble den Schrecken. **[V]** Halbieren
heißt: Geld und Energie zur Hälfte, jedes Stück (Stempel, Modul, Münze) geht mit 50 % Chance verloren. Im
Rechenmodell bringt es bei 10 und 20 % Fumble je Hand rund 55 % mehr.

**Overflow.** Der Erlaß greift, sobald der Spieler die Runde annimmt. Schulden geben keinen Mult mehr; erst der Patch
Uptime bringt welchen. Über 100 % Erlaß (nur mit Unterlauf) kommt der Überschuß als Geld dazu: $50 Schulden bei 120 % ergeben $10.
Drei legendäre Unterlauf und zwei Adressraum erlassen $187 je Runde; das ist gewollt **[E]**.

**Prognose [V].** Hände mit der angesagten Kombination zählen mehr, alle anderen halb. Der Faktor hängt am Rang,
sonst sagt jeder immer das Paar an:

| Ansage | Faktor |
|---|---|
| Paar, Zwei Paare, Dreierpasch | ×2 |
| Kleine Straße bis Doppelter Dreierpasch | ×3 |
| Viererpasch mit Paar, Große Straße, Fünfer-, Sechserpasch | ×5 |

**Shader.** **[V]** Das Wachstum zählt schon für die laufende Hand, und das Material zahlt daneben, was es
immer zahlt. Mit drei Materialien je Hand sind das rund +96 Mult und +768 Basis über die 64 Hände nach Boss 1, wenn der Spieler bei EINER
Kombination bleibt. Nur im Angebot, wenn er schon Materialien hat.

**Hot-Swap.** **[V]** Es löst die Seite aus, die der Würfel ABGIBT, also die vor dem Neuwurf oben lag: Augen und
Material gehen sofort in die Hand, der Spieler sieht vorher, was ein Neuwurf einbringt. **[E]** Ein Fumble ist ein ganz
normaler Fumble, ohne Zusatzregel. **[V]** Die Auslösung gilt als ERNEUTE Auslösung (Rekursion kann greifen). Würfe, die
nicht fumblen können, lösen nichts aus, sonst brächten sie beliebig oft Punkte.

**Runtime.** „Rechts“ ist die Reihe, die der Spieler selbst legt (`player_order`). Eine weitergegebene Rune wandert
nicht weiter; der letzte Würfel hat keinen Nachbarn. Eine Rune wirkt, wenn ihre Seite in der genommenen Hand oben
liegt. **[V]** Nur im Angebot, wenn der Spieler schon Runen hat.

**Rekursion.** 20 % je ERNEUTER Auslösung, auch für die so gewonnenen: im Schnitt 0,25 weitere je erneuter
Auslösung. Vorschau und Fumble-Prüfung rechnen nur den sicheren Teil, die Ketten kommen beim Werten obendrauf.
**[E]** Zuschläge zur Chance schließen je einen Teil der LÜCKE bis 100 %: 80 % und dazu 50 % ergeben 90 %. So erreicht sie
nie 100 %. Fünf legendäre Verzweigungen ergeben 74 % (2,8 weitere), fünf legendäre Tail Call 87 % für den letzten
Würfel (6,4 weitere). **[V]** Nur im Angebot, wenn der Spieler eine Quelle erneuter Auslösungen hat.

Wahl: 1 aus 3, nie eine, die schon steht. Körper für Hot-Swap, Runtime und Rekursion fehlen noch.

### Patches und Firmware

- **[E]** Mindestens fünf verschiedene Patches je Expansion (Runtime nur vier), jeder in fünf Seltenheiten: Normal, Ungewöhnlich,
  Selten, Episch, Legendär. Höhere Seltenheit heißt stärkere Wirkung.
- **[E]** Dazu ein bis zwei Verbesserungen, die es nur legendär gibt und die das Verhalten grundlegend ändern.
  Name **[V]**: Firmware.
- **[E]** Derselbe Patch darf bis zu FÜNFMAL stecken, auch in verschiedenen Seltenheiten. Firmware gibt es nur einmal.
- **[V]** Gleiche Patches ADDIEREN sich, nie multiplizieren. Einzige Ausnahme **[E]**: die Chancen der Rekursion. Darum steht jeder Wert als Zuschlag da, nie als
  Endwert („zählt 80 %“) oder Takt („alle 3 Runden“).
- **[V]** Kein Exemplar verfällt: eine Wirkung mit natürlicher Grenze erreicht sie erst mit fünf legendären, oder sie
  zählt über 100 % hinaus weiter (Schnellstart, Unterlauf).
- **[V]** Höchstens sechs Patches je Expansion. Firmware belegt einen der fünf Plätze, höchstens eine je Expansion.
- **[E]** Boss 4 bietet Firmware an, dazu liegt sie sehr selten und teuer im Patch-Feld.
- **[V]** Schafft eine Firmware ab, worauf ein Patch sich bezieht, wird er nicht mehr angeboten; steckt er schon,
  sagt die Wahl es vorher an.
- **[?]** Farben: Grün und Violett für „Ungewöhnlich“ und „Episch“ sind hier Geld und Energie. Die Kachel zeigt
  die Stufe darum auch mit ein bis fünf Punkten.

Vom Spieler durchgesehen am 2026-12-17; was er nannte, gilt. Vorschlag **[V]** sind noch die Patches von Backup
und die Zwischenwerte, zu denen er nur Anfang und Ende nannte.

#### Rollback

| Patch | Wirkung | Normal | Ungewöhnlich | Selten | Episch | Legendär | 5× Legendär |
|---|---|---|---|---|---|---|---|
| Crashdump | Mult für die Hand, die zurückgerollt wurde | +4 | +7 | +11 | +16 | +25 | +125 |
| Diff | Der verunglückte Wurf gibt einen Teil seiner Augen als Basis in die Hand | 50 % | 75 % | 100 % | 150 % | 250 % | 1250 % |
| Fallback | Prozentpunkte weniger, die jeder weitere Fumble der Runde kostet (Grundwert 50 %) | −2 | −4 | −6 | −8 | −10 | −50 |
| Versionierung | Je Runde lädt ein weiterer Rollback auf; bei 100 % steht er bereit, ein Rest bleibt stehen | 10 % | 15 % | 20 % | 30 % | 40 % | 200 % |
| Fehlerprämie | Geld je Rollback | $2 | $4 | $6 | $9 | $12 | $60 |
| Clean Run | Geld am Rundenende, wenn der Rollback nicht gebraucht wurde | $3 | $6 | $9 | $13 | $18 | $90 |

- **Firmware Undo:** Einmal je HAND darfst du den letzten Neuwurf zurücknehmen, auch ohne Fumble. Dafür kostet jeder nicht zurückgenommene Fumble ALLE Punkte.
- **Firmware Fork:** Der verunglückte Wurf geht nicht verloren: Sein Block kommt am Ende der Runde noch einmal als eigene Hand.

#### Backup

| Patch | Wirkung | Normal | Ungewöhnlich | Selten | Episch | Legendär | 5× Legendär |
|---|---|---|---|---|---|---|---|
| Inkrement | Prozentpunkte, um die die Reihe je Schritt stärker wächst (Grundwert 20 %); der Deckel von 10 Schritten bleibt | +2 | +3 | +4 | +6 | +8 | +40 |
| Redundanz | Prozentpunkte weniger, die ein Fumble den Topf kostet (Grundwert 50 %) | −2 | −4 | −6 | −8 | −10 | −50 |
| Archiv | Um so viel wachsen Geld und Energie im Topf zu jedem Rundenbeginn | +2 % | +4 % | +6 % | +8 % | +10 % | +50 % |
| Freigabe | Mult für jede Hand, je Schritt der Reihe | +0,25 | +0,5 | +0,75 | +1 | +1,5 | +7,5 |
| Wartungsvertrag | Geld für jedes Rundenende, an dem der Topf gefüllt stehen bleibt | $2 | $4 | $6 | $9 | $12 | $60 |
| Snapshot | Prozentpunkte weniger, die das Auszahlen die Reihe kostet (Grundwert 50 %) | −2 | −4 | −6 | −8 | −10 | −50 |

- **Firmware Cold Storage:** Kein Fumble greift den Topf mehr an, er setzt nur die Reihe auf null. Dafür läßt sich der Topf erst nach dem Sieg über den nächsten Boss auszahlen.
- **Firmware Live-System:** Der Topf zahlt nie mehr aus. Statt dessen zählt jede Hand 5 % mehr je Punkt seines Werts. Nach jedem Boss beginnt er leer.

#### Bootloader

| Patch | Wirkung | Normal | Ungewöhnlich | Selten | Episch | Legendär | 5× Legendär |
|---|---|---|---|---|---|---|---|
| Schnellstart | Anteil der Punkte, den die erste Hand doch bringt | 8 % | 15 % | 25 % | 35 % | 50 % | 250 % |
| Taktrate | Um so viel vom Mult der ersten Hand wächst der Zuschlag nach jeder weiteren Hand | +4 % | +8 % | +12 % | +18 % | +25 % | +125 % |
| Treiber | Anteil der BASIS der ersten Hand, der auch zu jeder weiteren kommt | 10 % | 20 % | 30 % | 45 % | 60 % | 300 % |
| Signatur | Wiederholst du die Kombination der ersten Hand, zählt der Zuschlag mehr | +25 % | +50 % | +75 % | +100 % | +150 % | +750 % |
| Standby | Geld je ungespieltem Block | $2 | $4 | $6 | $9 | $12 | $60 |

- **Firmware Dauerbetrieb:** JEDE Hand gibt ihren Mult an alle folgenden Hände der Runde weiter, nicht nur die erste. Ohne Punkte bleibt weiterhin nur die erste **[V]**. Weitergegeben wird der eigene Mult, nie der empfangene; sonst verdoppelte er sich mit jeder Hand **[V]**.

#### Overflow

| Patch | Wirkung | Normal | Ungewöhnlich | Selten | Episch | Legendär | 5× Legendär |
|---|---|---|---|---|---|---|---|
| Adressraum | Zusätzlicher Schuldenrahmen | $10 | $20 | $30 | $45 | $60 | $300 |
| Unterlauf | Prozentpunkte, die zu Rundenbeginn zusätzlich erlassen werden (Grundwert 20 %); was über 100 % geht, gibt es als Geld | +5 | +10 | +15 | +22 | +30 | +150 |
| Uptime | Mult je Runde in Folge, in die du mit Schulden gehst (gezählt vor dem Erlaß) | +1 | +2 | +3 | +4 | +6 | +30 |
| Rabattcode | Solange du Schulden hast, kostet das Regal weniger | 3 % | 5 % | 8 % | 11 % | 15 % | 75 % |
| Umbuchung | Dieser Anteil der erlassenen Dollar kommt als Energie dazu; Bruchteile sammeln sich an | 0,5 % | 1 % | 1,5 % | 2 % | 3 % | 15 % |

- **Firmware Wraparound:** Triffst du deinen Schuldenrahmen GENAU, springt das Konto um: aus −$50 werden +$50. Einmal je Etappe.
- **Firmware Absolutwert:** Das Vorzeichen ist egal: Bist du zu Rundenbeginn im Plus, bekommst du denselben Anteil deines Geldes als Zins. Gerechnet wird höchstens bis zum DREIFACHEN deines Schuldenrahmens.

#### Prognose

| Patch | Wirkung | Normal | Ungewöhnlich | Selten | Episch | Legendär | 5× Legendär |
|---|---|---|---|---|---|---|---|
| Modellgröße | Faktor eines Treffers zusätzlich | +0,25 | +0,5 | +0,75 | +1 | +1,5 | +7,5 |
| Fehlertoleranz | Prozentpunkte, die eine Hand daneben mehr zählt (Grundwert 50 %) | +4 | +7 | +10 | +15 | +20 | +100 |
| Übertreffer | Prozentpunkte, die eine HÖHERE Kombination als die angesagte mehr zählt (Grundwert 50 %) | +5 | +10 | +15 | +20 | +30 | +150 |
| Lernrate | Mult je Treffer in Folge | +2 | +3 | +5 | +8 | +12 | +60 |
| Trainingsdaten | Mult, dauerhaft, je Runde mit mindestens einem Treffer | +0,5 | +1 | +1,5 | +2 | +3 | +15 |
| Belohnung | Geld je Treffer | $1 | $2 | $3 | $4 | $5 | $25 |

- **Firmware Autopilot:** Das Gerät sagt selbst an, für jeden Block eine eigene Kombination. Ein Treffer zählt ×25, daneben zählt voll. **[V]** Es sagt nie weniger als eine Kleine Straße an, sonst träfe fast jede Hand.
- **Firmware Ensemble:** Du sagst DREI Kombinationen an. Jede zählt nur einmal, mit doppeltem Faktor; jede andere Hand zählt nichts.

#### Shader

„Wachstum“ ist, was die genommene Kombination dauerhaft bekommt.

| Patch | Wirkung | Normal | Ungewöhnlich | Selten | Episch | Legendär | 5× Legendär |
|---|---|---|---|---|---|---|---|
| Sättigung | Mult-Wachstum je Material zusätzlich (Grundwert +0,5) | +0,2 | +0,4 | +0,6 | +0,8 | +1 | +5 |
| Grundierung | Basis-Wachstum je Material zusätzlich (Grundwert +4) | +1 | +2 | +3 | +4 | +6 | +30 |
| Farbtiefe | Wachstum stärker je VERSCHIEDENEM Material in der Hand | +10 % | +20 % | +30 % | +45 % | +60 % | +300 % |
| Kontrast | Liegen drei gleiche Materialien, wächst der Mult einmal zusätzlich | +0,5 | +0,75 | +1 | +1,5 | +2 | +10 |
| Relief | So viel eines Materials zählt eine Rune; über 100 % zählt sie für mehrere | 20 % | 40 % | 60 % | 80 % | 100 % | 500 % |

- **Firmware Global Illumination:** Das Material läßt ALLE Kombinationen wachsen, jede um ein Viertel.
- **Firmware Monochrom:** Du wählst EINE Kombination. Nur sie wächst noch, aber doppelt und durch jede Hand, egal was du nimmst.

#### Hot-Swap

| Patch | Wirkung | Normal | Ungewöhnlich | Selten | Episch | Legendär | 5× Legendär |
|---|---|---|---|---|---|---|---|
| Durchsatz | Die abgegebenen Augen zählen mehr | +5 % | +8 % | +12 % | +18 % | +30 % | +150 % |
| Warteschlange | Mult, der mit jedem neu geworfenen Würfel der Hand steigt: der erste gibt 1×, der zweite 2×, der dritte 3× diesen Wert … | +0,5 | +1 | +1,5 | +2,5 | +4 | +20 |
| Burst | Mult, wenn du mindestens vier Würfel zugleich neu wirfst | +5 | +10 | +15 | +23 | +35 | +175 |
| Puffer | Ein Fumble kostet weniger Punkte (Grundwert 50 %, mit −10 % also 40 %) | −2 % | −4 % | −6 % | −8 % | −10 % | −50 % |
| Einbrennen | Augen, um die die abgegebene Seite dauerhaft wächst, je Würfel einmal je Runde | +1 | +2 | +3 | +4 | +6 | +30 |
| Tauschprämie | Geld für den ersten Neuwurf jeder Hand | $1 | $2 | $3 | $4 | $5 | $25 |

- **Firmware Dauerlast:** Umgekehrt: Bei jedem Neuwurf lösen die Würfel aus, die du BEHÄLTST, nicht die geworfenen.
- **Firmware Plug and Play:** Auch der erste Wurf zählt: Alle sechs Würfel lösen beim Landen aus.

#### Runtime

| Patch | Wirkung | Normal | Ungewöhnlich | Selten | Episch | Legendär | 5× Legendär |
|---|---|---|---|---|---|---|---|
| Logbuch | Mult je wirkender Rune, steigend: die erste der Hand gibt 1×, die zweite 2×, die dritte 3× diesen Wert …; weitergegebene zählen mit | +1,5 | +2 | +2,5 | +3 | +4 | +20 |
| Threading | Chance, daß ein weitergegebenes Echo noch einmal auslöst; je volle 100 % einmal sicher | 10 % | 20 % | 30 % | 40 % | 60 % | 300 % |
| Heap | Eine weitergegebene Ernte läßt die Kombination stärker wachsen (Grundwert 20 %) | +10 % | +15 % | +20 % | +30 % | +40 % | +200 % |
| Firewall | Basis je weitergegebenem Schild | +6 | +10 | +15 | +22 | +35 | +175 |

- **Firmware Broadcast:** Eine Rune wirkt für ALLE Würfel der Hand statt nur für den rechten. Jede Runensorte zählt dabei nur einmal je Hand.
- **Firmware Installer:** Trägt die Seite rechts von einer Rune selbst keine, wird die Rune dauerhaft auf sie kopiert, einmal je Hand. **[V]** Es trifft die erste passende von links; das Weitergeben bleibt.

#### Rekursion

| Patch | Wirkung | Normal | Ungewöhnlich | Selten | Episch | Legendär | 5× Legendär |
|---|---|---|---|---|---|---|---|
| Verzweigung | Schließt so viel der Lücke bis 100 % Chance | 3 % | 6 % | 10 % | 15 % | 20 % | Chance 74 % |
| Stapeltiefe | Mult je Auslösung aus einer Kette | +1 | +2 | +3 | +4 | +6 | +30 |
| Tail Call | Dasselbe, nur für den LETZTEN Würfel der Reihe | 5 % | 10 % | 15 % | 22 % | 30 % | Chance 87 % |
| Basisfall | Augen, um die die Seite jedes Mal dauerhaft wächst, wenn Rekursion NICHT greift | +1 | +2 | +3 | +4 | +6 | +30 |
| Rückgabewert | Geld je Glied einer Kette ab dem dritten: bei fünf Gliedern also dreimal | $1 | $2 | $3 | $4 | $6 | $30 |
| Memoisierung | Mult je Glied der längsten Kette, für alle weiteren Hände der Runde | +1 | +2 | +3 | +4 | +6 | +30 |

- **Firmware Binärbaum:** Ein Treffer löst ZWEI zufällige Würfel der Hand aus statt noch einmal denselben. Die Chance steht fest bei 30 %.
- **Firmware Schleifenzähler:** Jede zehnte Auslösung des Laufs läßt alle Würfel der Hand noch einmal auslösen. Diese können keine Rekursion auslösen und zählen selbst nicht mit **[V]**.

## 3. Der Topf

**[E] Es gibt EINEN Topf.** Er bleibt über Runden hinweg stehen, der Spieler zahlt ihn aus, wann er will, und ein Fumble
leert ihn. Er ist ein Körper, der sich sichtbar füllt.

### Platz und Körper: der GLASBODEN
**[E]** Der Boden der Wurfgrube ist Glas, der Topf liegt darunter. Alles Weitere **[V]**.
Entwurf: `tools/blender_topf_glasboden.py` und `tools/topf_glas_sheet.py` → `E:/Generated Images/Fumble/topf_2026-12-17/glas_*.png`.

- **Plattform**: die Ware liegt auf einer geteilten Stahlplatte dicht unter dem Glas. Je mehr kommt, desto tiefer sinkt sie: die
  oberste Lage bleibt gleich nah, jedes Stück in seiner echten Größe. Wenig Ware liegt als Haufen in der freien Mitte.
- **Unbegrenzt**: Geld tauscht sich in größere Chips wie im Chip-Tray; höchstens rund 250 Körper liegen wirklich da, tiefere Lagen
  stehen nur in der Zahl.
- **Lesbarkeit**: liegen Würfel, dimmt die Ware auf etwa 60 %, übervoll auf 50 %, und unter jedem Würfel liegt ein weicher
  Schatten. Zwischen den Händen leuchtet sie voll.
- **Anzeigen**: oben im Glas, was drin ist; unten in der Mitte die REIHE (hell, nicht gold: Gold ist Mult); im Zielbalken rechts die
  nächste Ware, darunter fünf Punkte für die Überladungen.
- **Einzahlen**: die Ware fällt durch eine kurz geöffnete Scheibe auf den Haufen, je Überladung ein Schub.
- **Auszahlen**: Knopf in der Mitte, nur zwischen den Händen; darunter, was er die Reihe kostet. Das Glas fährt auseinander, die
  Plattform hebt die Ware heraus, dann reist sie als Licht an ihren Platz.
- **Fumble**: das Randlicht wird rot, die Plattform klappt an der Naht auf, alles stürzt unter den liegenden Würfeln weg.
  Mit Backup öffnet sich nur EINE Hälfte.
- **Beim Bau zu prüfen**: die Ware als MultiMesh oder schlafende Körper (30 bis 250 Stück auf schwacher Grafik), und ob das
  Gruben-Display (`sunk_floor_skin`, Wellen, Schrift) auf dem Glas liegen bleiben kann.

Verworfen: Becken im Hub, Glasturm, Münzschieber, Rinne über dem Zielbalken (`tools/blender_topf_variants.py`).

### Was ihn füllt
**[E]** Jede erreichte ÜBERLADUNG legt sofort Ware hinein: **Wert = Reihe × Nummer der Überladung**. Alle fünf in einer
Hand bei Reihe ×2,4 geben also 2,4 + 4,8 + 7,2 + 9,6 + 12 = 36.

- **[V] Überladung 1 ist der Blind selbst.** So bringt jede geschaffte Runde etwas, und die fünf Stufen von heute
  (`OVERCHARGE_STAGES`) bleiben. Nach der fünften endet die Runde, wie heute.
- **[V] Balken**: nach dem Blind beginnt der nächste bei der HÄLFTE des Blinds, dann verdoppelt er sich. Heute verlangt
  schon die zweite Stufe das Dreifache des Blinds.

| Überladung | Balken bei Blind 400 | Punkte insgesamt | heute | zählt |
|---|---|---|---|---|
| 1 (Blind) | 400 | 400 | 400 | ×1 |
| 2 | 200 | 600 | 1.200 | ×2 |
| 3 | 400 | 1.000 | 2.800 | ×3 |
| 4 | 800 | 1.800 | 6.000 | ×4 |
| 5 | 1.600 | 3.400 | 12.400 | ×5 |

- **[V]** Ein voller Balken zahlt nur EINMAL je Runde, auch wenn der Topf danach ausgezahlt wurde oder verloren ging.

### Die Reihe
- **[E]** Sie beginnt bei ×1 und steigt um 0,2 mit jeder Hand, die in den Topf einzahlt, über Runden hinweg.
- **[V]** Sie steigt NACH der Hand: alle Überladungen einer Hand zählen mit derselben Reihe. Eine Hand, die keinen Balken
  füllt, hebt sie nicht, bricht sie aber auch nicht.
- **[V]** Deckel bei 10 Schritten, also ×3.
- **[E]** Auszahlen senkt sie. **[V]** Es halbiert die Schritte, abgerundet: ×2,4 (7 Schritte) wird ×1,6 (3 Schritte).
- Gerechnet (20 Runden, 4 Hände, beste feste Schwelle): kostet das Auszahlen drei Schritte oder die ganze Reihe, lohnt sich bei
  20 % Fumble je Hand nur noch sofortiges Auszahlen. Beim Halbieren bleibt Stehenlassen etwas besser (87 gegen 77), bei
  10 % deutlich (127 gegen 97).
- **[E]** Ein Fumble setzt sie auf ×1.

### Was hineinkommt
**[E]** Geld, Energie, Stations-Münzen, Stempel und Module. Rund 75 % des Lohns sind GELD. Jede Ware hat eine CHANCE (wie
selten sie ist) und einen PREIS, der sagt, wie viele Stücke der Wert ergibt. Patches liegen nie darin.

**[V]** Ablauf je Überladung: eine Ware ziehen, aber nur unter denen, deren Preis der Wert deckt; Stücke = Wert ÷ Preis,
abgerundet; der Rest wird Geld. Kleine Überladungen geben so fast nur Geld, große die seltenen Dinge, ohne weitere Regel.

Geeicht am 2026-12-18 (`Pot.WARE_CHANCE`, `Pot.WARE_PRICE`, `Pot.MONEY_PER_VALUE`; Herleitung in `docs/balance_topf_expansions.md`):

| Ware | Chance | Preis je Stück | bei Wert 2,4 | bei Wert 12 |
|---|---|---|---|---|
| Geld | 69 % | ½ (Wert 1 = $2) | $4 | $24 |
| Energie | 13 % | 1 | 2 und $0 | 12 |
| Stations-Münze | 10 % | 4 | – (Geld) | 3 |
| Stempel oder Modul | 8 % | 4 | – (Geld) | 3 |

Im Simulator bringt der Topf rund $16 je Runde, 33 Energie und 2–3 Münzen je 20 Runden; 78 % der Ziehungen sind Geld.

- **[V]** Die nächste Ware wird vorab gezogen und steht neben dem Balken („noch 200 Punkte: 2 Energie“). Sinkt die Reihe
  danach und der Wert deckt sie nicht mehr, wird sie zu Geld.
- **[?]** Viel Ware auf einmal: wohin mit Stempeln bei vollem Lager und mit Energie über dem Deckel? (Vorschlag: Stempel
  warten wie freie Lieferungen, Energie wird zu Geld wie heute.)

### Auszahlen
- **[E]** Jederzeit. **[V]** „Jederzeit“ heißt zwischen den Händen und zwischen den Runden, nie solange Würfel liegen:
  sonst zahlte jeder unmittelbar vor einem gewagten Neuwurf aus.
- **[V]** Immer der ganze Topf, nie ein Teil.
- **[V]** Es beendet die Runde nicht. Runde beenden und Topf auszahlen sind zwei Knöpfe; „Kassieren“ bleibt das Wort für die
  Runden-Abrechnung.
- **[E]** Jeder UNGESPIELTE Würfel hebt die Runden-Abrechnung, wie heute ($1 je Würfel, `MONEY_PER_UNUSED_DIE`).

### Der Topf und der Boss
- **[V]** Der Sieg über den Boss zahlt wie Überladung 6 ein, jeder Aufschub hebt die Nummer um 1 (7, 8 …). Das ist der Lohn
  fürs Aufschieben, und wer vorher auszahlt, geht mit halber Reihe in den Kampf.
- **[V]** In der Boss-Runde gibt es sonst keine Überladung. Ein Fumble leert den Topf auch dort.
- **[E]** Fester Lohn des Bosses, nicht im Topf: die Expansion und daneben eine Seelen-Karte.

### Stations-Münzen
- **[E]** Die Stationen der Werkstatt bleiben, sind aber nur noch über Stations-Münzen erreichbar. Münzen kommen NUR aus dem Topf.
- **[E]** Eine Münze öffnet die Bucht für EINE Benutzung. Drei zufällige der neun Stationen stehen zur Wahl, der
  Spieler nimmt eine, benutzt sie einmal, und das Gitter schließt wieder.
- **[V]** Nie zur Wahl stehen Stationen ohne Ziel (Seelenschmiede ohne einen Würfel mit Seele, Verschmelzer ohne
  drei gleiche Stempel).
- **[V]** Zwischen den Runden, im selben Fenster wie das Prägen; mehrere Münzen nacheinander sind erlaubt.
- **[V]** Die Münze IST der Preis: die heutigen Kosten je Benutzung (Geld, Energie) fallen weg.
- **[V]** Eine geöffnete Station wartet, bis sie benutzt ist. Münzen verfallen nicht.
- **[V] Körper**: eine schwere Münze. Der Spieler wirft sie im Trage-Bogen ein, das vorhandene Rollgitter
  (`StationBayBody`) fährt hoch. Das Schild „AB RUNDE 4“ wird „MÜNZE EINWERFEN“.

## 4. Das Patch-Feld im Laden

- **[E]** Ein Feld im Laden verkauft NUR Patches, und nur dort gibt es welche. Geld aus dem Topf wird so zu Patches.
- **[E]** Es bietet EINEN Patch (2026-12-18, vorher drei). **[V]** Er liegt offen mit Wirkung, Seltenheit, Expansion und Preis;
  nach dem Kauf ist das Feld bis zum nächsten Nachschub leer.
- **[V]** Es steht im REGAL neben den vier Paket-Bahnen und kostet Geld. Nachschub tauscht ihn mit.
- **[V]** Nur Patches für Expansions, die der Spieler hat. Bis zum ersten Boss ist das Feld zu („KEINE EXPANSION“).
- **[V]** Wer kauft, steckt sofort; sind alle fünf Plätze voll, wählt er den alten, der weicht.

Geeicht am 2026-12-18 (`Patch.PRICES`, `Patch.FIRMWARE_PRICE`; `docs/balance_topf_expansions.md`):

| Patch | Normal | Ungewöhnlich | Selten | Episch | Legendär | Firmware |
|---|---|---|---|---|---|---|
| Chance je Platz | 40 % | 28 % | 18 % | 10 % | 3 % | 1 % |
| Preis | $10 | $14 | $19 | $26 | $38 | $60 |

Maßstab: ein Charm kostet $6–20, ein Stempel-Paket $9–25.

## 5. Der Fumble

- **[E]** Ein Fumble verliert die ganze Hand, das Spiel geht mit dem nächsten Block weiter. Er beendet die
  Runde nicht.
- **[E]** Er kostet zusätzlich die HÄLFTE aller bisher gesammelten Punkte.
- **[E]** Der GANZE Topf ist verloren und die Reihe steht wieder auf ×1; mit Backup halbiert sich nur der Topf.
- **[E]** Das gilt für JEDEN Fumble, auch vor erreichtem Blind: sonst wäre ein mitgebrachter Topf die halbe Runde lang sicher.
  Die Härte ist gewollt: das Spiel heißt so.
- **[E]** Fumblen kann weiter nur ein Neuwurf.
- **[E]** Ein erreichter Blind bleibt erreicht: kein Fumble wirft die Punkte unter ihn.
- **[V]** Ebenso bleibt jede erreichte Überladung erreicht: die Punkte fallen nie unter den letzten vollen Balken.
- **[E]** Ein zurückgerollter Fumble (Expansion Rollback) rettet Hand und Punkte, halbiert aber den Topf.
- **[E]** Gezeigt wird nur die Stufe des Fumble-Risikos (fünf Stufen samt Farbe), nie eine Prozentzahl; der Neuwurf-Knopf trägt
  ihre Farbe und bei vollem Topf „· Topf!“. „Nehmen“ nennt, was die Kombination bringt („Nehmen · 112“), nie die Punkte der Hand.

## 6. Offen für Eichung und Bau

Die Regeln stehen; nichts hiervon muß vor dem Bauplan entschieden werden.

- Chancen und Preise von Topf und Patch-Feld; Blind-Kurve und Boss (`tools/sim`).
- Fallback und Puffer mildern nur den Verlust an Punkten. Nach dem Blind hält der letzte volle Balken sie ohnehin, dann tun
  beide fast nichts.
- Nebenwetten verlangen 2 bis 5 Überladungen (`side_bet.gd`), dazu die Charms Überflieger und Füllhorn: mit den kleineren
  Balken leichter. Vorerst in Ordnung **[E]**.
- Charms und Seelen, die einen Fumble verzeihen, retten auch Topf und Reihe. Vorerst in Ordnung **[E]**.
- Körper für Hot-Swap, Runtime und Rekursion fehlen, dazu die Farben der Seltenheiten.
- ENDLOS-MODUS nach Boss 5: kommt später. Bis dahin verhält sich der Topf vor der letzten Runde wie immer **[E]**.

## 7. Rundenfolge: BOSS AUF ANSAGE

- **[E]** Eine ETAPPE sind 4 Runden, danach bietet sich der Boss an: annehmen oder aufschieben.
- **[E]** Jedes Aufschieben ist eine weitere Runde. Es hebt den Lohn des Bosses (Abschnitt 3) und würfelt die KONDITION des
  Bosses neu.
- **[E]** Nach einem Boss vergehen immer 4 Runden bis zum nächsten Angebot, egal wie lange aufgeschoben wurde.
- **[E]** Der Blind wächst je Runde um eine steigende Rate (geeicht: 15 %, 20 %, 25 %, 30 % …, `BLIND_GROWTH_BASE`,
  `BLIND_GROWTH_STEP`); nach einem Boss beginnt die RATE wieder unten. Der Blind selbst fällt nicht zurück.
- **[E]** Der 5. Boss ist das Ende des Laufs. Wer nie aufschiebt, spielt 20 Runden und 5 Bosse.
- **[E]** Das Ziel des Bosses wächst beim Aufschieben mit, es friert nicht ein.
- **[E]** Es beträgt **250 %** des laufenden Blinds (so viel wie Überladung 3), dazu kommt eine Kondition. Eine der Konditionen hebt es
  stattdessen auf **500 %** (heute `HIGH_EXPECTATIONS`, ×6).
- **[E]** Höchstens ZWEI Expansions (2026-12-18): Boss 1 und 2 geben je eine, Boss 3 einen von drei Patches ab Selten für die
  eigenen Expansions (ohne Firmware, gratis), Boss 4 eine legendäre Firmware, Boss 5 ist das Finale.
- **[E]** Ein verfehlter Blind beendet den Lauf, ein verlorener Boss auch.
- **[E]** Die ersten 4 Runden sind zum AUFBAUEN da: erste Charms, ein, zwei Verbesserungen, nichts Großes. Sie brauchen keine
  eigene Regel je Runde.

Geeicht am 2026-12-18: `BASE_GOAL` 200, Rate ab 15 %. Blind in der letzten Runde vor dem Boss, nie aufgeschoben:
rund 390 / 875 / 1.960 / 4.400 / 9.860 für Boss 1–5 (Herleitung und Läufe in `docs/balance_topf_expansions.md`).
Jedes Aufschieben hebt den Blind für den REST des Laufs um die Rate der zusätzlichen Runde.

Gründe zum Aufschieben sind also der höhere Lohn, eine weitere Runde für Topf und Reihe und eine unpassende Kondition, nicht ein leichterer
Kampf: leichter wird der Boss durchs Warten nur, wenn der Spieler schneller stärker wird als der Blind wächst.
Der 500-%-Boss ist die Ausnahme: nach einem Aufschub steht meist ein 250-%-Boss da, gemessen am alten Blind
bei 325 %. Ihn wird fast jeder aufschieben, der es sich leisten kann.

## 8. Was dafür weicht [E]

Leiterbahn (`path_map`, `PathMapView`), Schaltungen samt Löten, Runden-Mali und der Akt zu 6 Runden. Würfel,
Blöcke, Stempel, Laden, Charms und Module bleiben. Blind-Kurve und Einkommen müssen neu geeicht werden
(`tools/sim`).

## 9. Verworfen

- **Hausregeln** (eine Regel je Akt, der Boss spielt die abgelehnte): gefiel als „ein Akt baut eine
  Verbesserung“, ändert den Lauf aber zu langsam.
- **Die Maschine** (Wenn/Dann-Satz je Akt), **Fünf Blöcke, fünf Rollen**, **Gäste am Tisch**: nicht weiterverfolgt,
  als Quelle für Expansions und Patches brauchbar.
- **Feste Nacht** von 12 Runden mit freiwilligen Bossen: ersetzt durch den wachsenden Blind (Abschnitt 7).
- **Feste Etappen ohne Wahl** und ein **gemeinsames Ziel** über mehrere Runden.
- **Eingefrorenes Boss-Ziel** ab dem ersten Angebot: vom Spieler abgelehnt.
- **Expansion-Wahl vor dem Boss**, **erster Boss schon nach 2 Runden**, **eingebaute Patches je Aufschub**: vom
  Spieler abgelehnt.
- **Steigendes Tisch-Minimum** je Wurf und **Fumble beendet die Runde**: vom Spieler abgelehnt.
- **Kompressor, Dual-Core**: vom Spieler gestrichen, der Kompressor als zu umständlich. **Cache**: vorerst gestrichen.
- **Rollback als doppelte Rückzahlung** der Punkte: zu stark, ein Fumble hätte sich gelohnt.
- **Schulden, die den Blind heben** (Overflow).
- **Prime Directive** (Primzahlen): vom Spieler verworfen, ersetzt durch Hot-Swap.
- **Backup als Sicherung** (einmal je Runde sichern, zweiter Topf): vom Spieler abgelehnt. Danach kurz „der Topf bleibt über
  Runden stehen“; das gilt jetzt für jeden Topf.
- **Zwei Töpfe** (Runden-Topf und Boss-Topf), **Füllung als eine Zahl** mit Marken und der gedämpfte Zuwachs je Hand: ersetzt durch den einen Topf und Reihe × Überladung.
- **Mult für Schulden** (Overflow), **Shader ohne Kombinationen**, **Autostart**, **Shutdown**, **Garbage Collector**,
  **Auslagerung**, **Gastzugang**, **Syscall**, **Weiterleitung**, **Glanz**: vom Spieler gestrichen.
