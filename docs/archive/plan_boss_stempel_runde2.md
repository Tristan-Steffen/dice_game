# Plan: STEMPEL, Runde 2 — über die Kanten, VOR der Runde, mit Probieren

Spieler-Entscheid 2026-12-01 (abends). Baut auf `docs/archive/plan_boss_stempel.md` auf und
ändert drei Dinge: WIE ein Stempel paßt, WANN er gelegt wird und WIE gewählt wird.
Formen, Zell-Sorten, Rezepte je Stufe, Kanalregeln beim Legen, Seele durch die
Boss-Kondition und die Prämie bleiben.

## 1. Der Stempel paßt, wenn er auf den ECHTEN Würfel paßt

- Das flache Netz ist nur das BILD. Gelegt wird auf die Würfel-Oberfläche: ein
  Stempel darf über jede Kante laufen. Eine Linie aus vier Zellen kann also links
  aus dem Netz hinaus und rechts wieder herein (der Ring der vier Seiten) — und
  ebenso über Deckel und Boden.
- **Die Regel (rein, in `BossStamp`)**: eine Lage ist `{face, cell, turns}` — die
  Stempel-Zelle `cell` liegt auf Seite `face`, der Stempel ist um `turns`
  Vierteldrehungen gedreht, gemessen im Bild dieser Seite im Netz. Jede weitere
  Zelle findet ihre Seite durch ABROLLEN: vom Anker aus wird der Stempel Schritt für
  Schritt über die Nachbarschaft seiner Zellen abgelaufen, und jeder Schritt über
  eine Kante kippt das Bezugssystem mit (Normale n, Rechts r, Unten d als
  3D-Vektoren: ein Schritt nach rechts macht n' = r, r' = −n; nach unten n' = d,
  d' = −n; links und oben gespiegelt). Alle Formen des Katalogs sind Bäume, der
  Weg ist also eindeutig.
- Gültig ist eine Lage, wenn alle Zellen auf VERSCHIEDENEN Seiten landen. Kein
  Spiegeln.
- Jede Lage des flachen Netzes bleibt gültig und trifft dieselben Seiten wie
  bisher (ein Test hält das fest). `NET_CELLS` und die alten `placements()` nach
  Gitter-Anker sterben zugunsten von `faces_for(face, cell, turns) -> Array[int]`
  (leer = ungültig) und `placements()` als Liste aller gültigen Lagen.
- Das Bezugssystem je Seite (welche Würfelseite im Netz rechts bzw. unten von ihr
  liegt) steht als EINE Tabelle in `BossStamp` und wird gegen `DieNetView` und
  `DieDefinition.adjacent_faces`/`opposite_face` getestet.

## 2. Gelegt wird VOR der Runde, mit der Unterschrift

- Ablauf: Deal ansehen → Stempel aufs Netz legen → UNTERSCHREIBEN → die Runde
  beginnt. Deal und Lage werden in EINEM Zug gebucht:
  `GameRun.take_route(index, face, cell, turns) -> bool` prüft die Lage, prägt den
  Stempel, unterschreibt die Klausel. Ungültig = nichts gebucht.
- Boss-Karten tragen keinen Stempel: `take_route(index)` setzt die Seele.
- Weg: `pending_stamps`, `stamps_changed`, `place_stamp`, `place_pending_stamps`,
  `stamp_view_state`, der Halt „Stempel setzen“ nach dem Kassieren in
  `scene_root._on_round_complete`, der Rückfall in `grant_stress_reward`.
- `stamp_preview(index, face, cell, turns)` rechnet weiter die Seiten danach samt
  `fizzled` — jetzt für eine Karte der AUSLAGE (`route_offers[index]`).
- Der Wurf bleibt gesperrt, bis unterschrieben ist (`route_pending`, wie heute).

## 3. Wählen heißt PROBIEREN — Deal und Lage, bis „Unterschreiben“

- **Die Kamera**: solange die Deal-Wahl steht, rahmt sie die Deal-Karten in der
  Grube UND den Boss-Würfel am Hub darunter (ein TEMPORÄRER Rahmen ohne
  Moduswechsel, wie Raster und Paket-Öffnung; Rechtsklick verläßt ihn wie die
  Grube, die Probier-Lage bleibt dabei im Fenster stehen).
- **Der Hub** zeigt derweil die Seite BOSS-WÜRFEL (die umgebaute `StampPlaceView`,
  jetzt `DealDeskView`): groß das Netz, daneben der Stempel der GEWÄHLTEN Karte,
  „Drehen“ und der Knopf „Unterschreiben“. Sie wird aufgeschlagen, wenn die
  Deal-Karten in der Grube liegen, und weicht mit ihnen.
- **Karten**: ein Klick auf eine Deal-Karte WÄHLT sie nur (Gold-Saum), er
  unterschreibt nicht mehr. Die gewählte Karte läßt sich beliebig wechseln.
- **Legen**: der Zeiger über einer Netz-Zelle zeigt den GEIST (getroffene Seiten
  gesäumt, neue Augen grün, verpuffende Zellen grau mit Grund) — auch über die
  Kante hinweg, die getroffenen Seiten liegen im Netz dann nicht nebeneinander.
  Ein Klick HEFTET die Lage an (sie bleibt stehen, wenn der Zeiger geht), ein
  weiterer Klick woanders versetzt sie, „Drehen“ dreht sie an Ort.
- **Je Karte merkt sich das Fenster seine angeheftete Lage** — beim Hin- und
  Herschalten zwischen den Deals steht jede wieder da, wo man sie gelassen hat.
- **Unterschreiben** ist scharf, sobald eine Karte gewählt ist und ihr Stempel
  angeheftet liegt (Boss-Runde: sobald eine Karte gewählt ist; der Geist zeigt
  dort die Seele am Netz). Meldung `deal_signed(index, face, cell, turns)`,
  gebucht wird in scene_root.
- Nichts davon ist gebucht, bevor unterschrieben ist: Wahl, Lage und Drehung sind
  reiner Fenster-Zustand. Der Laufwechsel und eine neue Auslage räumen ihn.
- Sichtbar heißt bedienbar: Karten, Netz, Drehen und Unterschreiben nehmen Klicks
  im Rahmen der Deal-Wahl — die Hub-Seite also auch von der Gruben-Station aus.

## Umbau im Einzelnen

- `BossStamp` (data/): Abroll-Regel, Tabelle der Seiten-Bezugssysteme, `faces_for`,
  `placements`.
- `GameRun` (core/): siehe 2; `route_view_state()` je Karte `stamp` samt
  `placements`; `boss_die_state()` unverändert.
- `RouteChoiceView` (ui/): Klick wählt (`selected`, `route_selected(index)`), der
  Stempel bleibt auf der Karte sichtbar; die Überschrift sagt „Deal wählen · am
  Boss-Würfel legen und unterschreiben“.
- `DealDeskView` (ui/, aus `StampPlaceView`): `set_offers(route_view_state)`,
  `select(index)`, Geist, Anheften, Drehen, Unterschreiben; die Bausteine
  `stamp_grid`/`stamp_cell`/`fit_side` ziehen mit.
- `scene_root`: Seite und Rahmen mit der Deal-Wahl auf- und abbauen (ein
  idempotenter Abgleich neben `_sync_screen_action_buttons`, ein harter Weg für
  Laufwechsel), Wahl der Karte an die Hub-Seite reichen, `_on_deal_signed` →
  `run.take_route(...)` → der bisherige Weg von `_on_route_chosen`
  (Rundenstart-Effekte, Zurren). Klick-Weiterleitung für Hub-Seite und Karten im
  Rahmen. Der Komet Grube → Hub fällt (der Würfel steht ja im Bild); die
  getroffenen Zellen blitzen am Netz der Seite und am `BossDieView`.
- `CameraRig`: der Rahmen Deal-Karten ∪ Netz-Bereich der Hub-Seite. Gemessen und
  berichtet werden: Netz-Zelle und Karten-Stempel-Zelle in Bildschirm-px bei
  1280 × 720. Ist die Netz-Zelle kleiner als ~28 px, wächst das Netz auf der Seite
  (der Stempel daneben darf kleiner sein) oder der Rahmen schneidet den unteren
  Teil der Hub-Seite ab.

## Tests

- `test_boss_stamp.gd`: Abrollen (Linie 4 um den Ring von jeder Ring-Seite aus
  trifft alle vier Ring-Seiten; Linie 4 über Deckel und Boden; T-Stück auf dem
  Deckel trifft drei Ring-Seiten), nie eine Seite doppelt, jede alte Flach-Lage
  bleibt gültig mit denselben Seiten, die Bezugssystem-Tabelle gegen
  `DieDefinition`.
- `test_boss_die.gd`: `take_route` mit Lage bucht Klausel UND Stempel in einem Zug
  und genau die Vorschau; ungültige Lage bucht nichts und läßt die Auslage stehen;
  Boss-Karte ohne Lage; kein `pending_stamps` mehr; kopfloser Lauf über drei Blöcke.
- `test_deal_desk_view.gd` (aus `test_stamp_place_view.gd`): wählen, wechseln
  (Lage je Karte gemerkt), anheften, drehen, über die Kante legen,
  Unterschreiben erst mit Lage, Boss-Runde.
- `test_route_choice_view.gd`: Klick wählt statt zu unterschreiben.

## Doku und Probe

Punkt „Der BOSS-WÜRFEL“ in der Wurzel-`CLAUDE.md`, die Absätze in den
Ordner-Dateien, die Ausnahme-Liste unter *Sichtbar heißt bedienbar*.
Probe `tools/godot_boss_stamp_probe.gd` neu:
`E:/Generated Images/Fumble/boss_stempel_runde2_2026-12-01/` — der Rahmen der
Deal-Wahl mit gewählter Karte und Geist, eine Lage über die Kante, die Boss-Runde.

## OFFEN

- Der Rohwürfel als KÖRPER, auf dem man die Lage in 3D sieht (über die Kante liest
  das flache Netz nur als verstreute Zellen).
- Balance der Rezepte.

## Umgesetzt am 2026-12-01

Abweichungen vom Plan:

- Unter dem Zeiger liegt die Stempel-Zelle der MITTE (`DealDeskView.grip_cell()`, beim T-Stück
  die Mitte, bei der Linie 4 die zweite), auf der Seite gold gesäumt; zusammen mit den vier
  Drehungen erreicht sie jede der 24 Lagen.
- `placements()` nimmt Zelle 0 als Anker: je Form genau 24 Lagen. Alle Formen des Katalogs
  passen in jeder Lage (keine Form ist länger als 4), ungültig wird eine Lage nur bei fremder
  Seite oder Zelle; der Test der Doppel-Seite baut dafür eine Linie aus fünf Zellen von Hand.
- `GameRun.take_route(index, face := -1, cell := 0, turns := 0)`: die Vorgaben sind „keine
  Lage“, eine Stempel-Karte ohne Lage bucht also nichts. scene_root prüft die Lage vor der
  Zwangsversteigerung, damit keine Diskette umsonst ausgeworfen wird.
- Der Knopf heißt in Code `sign_deal()` (`sign` ist eine eingebaute Funktion).
- Die Seite bleibt nach der Unterschrift `DEAL_DESK_LINGER` 0,6 s stehen (`seal()`), damit die
  getroffenen Zellen blitzen; am Hub blitzen sie nach ihrem Abgang. Die Kamera fährt mit der
  Unterschrift auf die Grube zurück (`zoom_to(PIT, again)`).
- Der Rahmen schneidet die Hub-Seite unter der Hinweis-Zeile ab (`focus_rect()`); gemessen
  1280 × 720: Netz-Zelle 76,4 Bildschirm-px (145,6 Display-px), Stempel der Seite 39,0,
  Stempel-Zelle der Deal-Karte 19,3–20,6 Bildschirm-px (49,3 Display-px).
- `TableScreen.boss_stamp_comet` ist gestorben.

Nachtrag (Spieler-Wunsch): die Seite BOSS-WÜRFEL ist FLACH gebaut (Netz links, Stempel, Auskunft und Knöpfe rechts daneben; `DealDeskView.NET_HEIGHT_UNITS` 32), damit der Rahmen der Deal-Wahl niedrig bleibt und die Kamera näher steht.

Nachtrag 2026-12-01 (Spieler-Wünsche): Rechtsklick über der Seite dreht den Stempel im Uhrzeigersinn; statt „Drehen“ zwei Pfeil-Knöpfe (◀ ▶, `rotate(step)`); der Unterschrift-Knopf heißt „Wählen“ und glüht nicht mehr; die Zusammenfassung des Stempels („3 Zellen · +10 Augen“) ist auf Karte und Seite gestrichen. Blind-Aufschläge der Deals gelten nur noch ihrer Runde (`GameRun.round_blind_factor`, `Scope.ROUND`), die Pechsträhne ebenso.
