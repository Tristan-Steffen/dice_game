# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

**Fumble** — a Balatro-like 3D dice roguelike built in **Godot 4.7** (`gl_compatibility` renderer, Jolt physics). Code comments and in-game text are in **German**; identifiers are a mix. The whole game plays on a single table surface at world **Y = 0**, viewed as a "casino table screen": 2D UI is rendered into a `SubViewport` and displayed on a mesh. The table is a craps tub (`TableBodyView`: lacquer, leather, brass) around a deck that is a routed PCB (`PcbDeckView`, baked once by `TableScreen.bake_deck`; light traces are `LedStripView`, the packets on them `TracePulseView`).

**Comments:** keep them to the necessary minimum — short German one-liners that state a non-obvious rule, constraint, or design decision. Don't restate what the code already says, don't duplicate a `description` string that sits one line below, and don't write essay-length narrative blocks or "siehe X" cross-reference chains. When in doubt, cut it.

## Commands

The Godot binary lives outside the repo at `E:/Godot/Godot_v4.7-stable_win64_console.exe` (use the `_console` build so stdout/stderr are captured).

```bash
# Full test suite (headless, GUT). Exit code is non-zero on failure. --fixed-fps 60 entkoppelt die Frames von der Echtzeit.
E:/Godot/Godot_v4.7-stable_win64_console.exe --headless --fixed-fps 60 --path . -s addons/gut/gut_cmdln.gd -gconfig=res://.gutconfig.json -gexit

# ONE test script while working (~3 s; -gselect filtert nach Namensteil). -gtest fällt oft in die volle Suite durch.
E:/Godot/Godot_v4.7-stable_win64_console.exe --headless --fixed-fps 60 --path . -s addons/gut/gut_cmdln.gd -gdir=res://test/integration -gselect=test_stamp_stick -gexit

# Register newly added `class_name`s (EINMAL nach dem Anlegen/Umbenennen einer globalen Klasse):
E:/Godot/Godot_v4.7-stable_win64_console.exe --headless --path . --import

# Headless boot check:
E:/Godot/Godot_v4.7-stable_win64_console.exe --headless --path . --quit-after 200

# Visual/logic probe, IMMER mit --quit-after (Frames) und off-screen:
E:/Godot/Godot_v4.7-stable_win64_console.exe --path . --resolution 1280x720 --position 4000,2400 --quit-after 600 --script <path-to.gd>
```

- **Jeder Godot-Lauf endet von selbst**: jede Probe und jeder Boot trägt `--quit-after N` (eine vor ihrem `quit()` abgestürzte Probe lebt sonst unsichtbar weiter), läuft im VORDERGRUND mit gesetztem `timeout` (Suite 600 s, Probe 120 s). `run_in_background` und `sleep`-Polling auf Logdateien sind für Godot verboten.
- **Nie zwei Godot-Prozesse zugleich** — einer lastet die Maschine aus.
- **Erzeugte Bilder** (Sichtproben, KI-Läufe, Skill `asset-gen`) gehören nach `E:/Generated Images/Fumble/<Lauf>/`, nie ins Repo; nur der gewählte Gewinner wird nach `assets/` kopiert.
- CI (`.github/workflows/tests.yml`) fährt dieselbe Suite auf Linux in zwei Matrix-Jobs (`test/unit`, `test/integration`).

## Arbeitsweise
- **Delegiert wird nur bei echten FEATURE-WELLEN** (neue Mechanik, mehrere Subsysteme) — dann Plan-Datei in `docs/` + Opus-Subagent. Kleine Änderungen (Ein-/Zwei-Datei-Fixes, Maße, Farben, Bugs mit bekannter Wurzel) macht die Session selbst, ohne Plan-Dokument.
- **Getestet wird EINMAL AM ENDE**: währenddessen nur einzelne Skripte per `-gselect`, dann ein voller Suiten-Pass vor dem Commit; ein zweiter nur nach einem echten Fehlschlag. Jeder Agenten-Brief sagt das samt den Lauf-Regeln oben.
- **Der Balance-Simulator (`tools/sim/`) läuft nur auf ausdrückliche Ansage des Nutzers** — nie von selbst zum Kalibrieren, auch nicht in Agenten-Briefen. Neue Zahlen werden geschätzt und als ungemessen genannt.
- **Vor jeder Erfolgsmeldung** das Log mit `Ignoring|Parse Error` greppen: GUT überspringt kaputte Skripte still.
- **Tests parsen `scene_root.gd` nie** — nach Änderungen daran einmal headless booten. GUT-Eigenheiten: `test/CLAUDE.md`.
- Kennfarben-Aufnahmen, Pixel-A/B und Frame-Serien gehören zur Artefakt-Jagd, nicht zu Geschmacks-Änderungen.

### Pflege dieser Dateien
- **Ändert sich etwas, wird sein Absatz UMGESCHRIEBEN** — nie ein neuer Punkt angehängt, der einen alten für „Geschichte“ erklärt. Gestorbenes wird gelöscht; Git und die Pläne unter `docs/` bewahren es.
- Hier steht nur, was JEDE Session braucht (Ziel: unter 20 KB). Details eines Subsystems gehören in die CLAUDE.md seines Ordners, gemessene Pixel und Herleitungen in den Plan, Zahlen in die Konstante im Code.
- Widerspricht eine Datei dem CODE, gilt der Code, und die Datei wird im selben Zug berichtigt. Der alte Wortlaut aller CLAUDE.md-Dateien liegt in `docs/archive/claude_md_*_2026-12-16.md`: nur zum Nachschlagen, größtenteils überholt.

## Architecture

### Layered `scripts/` — the folder IS the dependency rule
`core/` and `data/` must not import from folders below them. New scripts are placed by layer, not by feature:

- **`data/`** — reine `Resource`-Records; jede Id als `const`-String (single source of truth).
- **`core/`** — pure Logik, **keine Nodes** (`RefCounted`/static): Scoring, Effekt-Auflösung, `GameRun`, Energie.
- **`dice/`** — der physische Würfel: Physik, Builder, Face-Display, Trays, das Aufklappen (`DieBloom`).
- **`table/`** — 3D-Körper, Kamera und das Tisch-Display samt Bühnenmaschinerie und Licht-Routing.
- **`ui/`** — 2D-Fenster und Styling im Tisch-Display.

Jeder Ordner hat eine eigene CLAUDE.md, die beim Anfassen seiner Dateien lädt. Wer ein Subsystem anfaßt, liest zuerst dessen Abschnitt dort; Rechtecke und Texte stehen in `ui/`, die Körper dazu in `table/`.

### `scene_root.gd` — the single coordinator
Top-level `Node3D`. Owns exactly one `GameRun`, wires its signals to the UI and drives the round: throw → score → take/reroll → Blind geschafft → Auszahlungs-Seite, die nach einem Boss-Sieg vor „Kassieren“ den Topf an der Grube nimmt (`_pot_payout_hold`) → Laden → „Fertig“ (`_on_shop_closed` → `advance_round`) → Werkstatt (mit wartender Boss-Karte erst die Grube, die Entscheidung fährt dann zur Werkstatt) → deren FERTIG in die Grube; nach einem Boss-Sieg hält die Wahl der Expansion, nach der letzten Runde der Etappe die Boss-Karte (`_decide_boss`). Views mutate state **only** through `GameRun` methods. It forwards the mouse into the `SubViewport` (`_forward_screen_mouse`; `_screen_forwards_pixel` entscheidet, welchem sichtbaren Fenster ein Pixel gehört). Camera raycasts go through `_ray_pick(pos, mask)`, click zones through `_add_click_zone`; Stationen sind `CameraRig.Mode`.

### Globale Invarianten
- **Buchung vor dem Licht**: `GameRun` bucht zuerst und atomar, die Zeremonie zeigt nur an. Ungültig heißt: nichts gebucht. Die wenigen Zeremonien, die am Einschlag buchen, sind phase-/run-guarded.
- **Endzustand zuerst**: jede Fahrt schreibt erst den fertigen Zustand und fährt dann den Weg dorthin; ein abgebrochener Tween darf nichts schulden. Ein Klick springt ans Ende.
- **EIN idempotenter Schreiber je Körper** (meist `seat(state, hard)`) und EIN harter Aufräum-Pfad (`settle_hard`, in scene_root `_…_hard`), mit Generations- und Lauf-Marken; gerufen u. a. beim Laufwechsel und Rundenbeginn. Abgleiche laufen je Bild als `_sync_…`.
- **ui/ fasst nie Körper an**: Fenster malen bzw. MELDEN Rechtecke und Zustände in Display-Pixeln, scene_root stellt die Körper aus `table/`.
- **EINE Größe je Ding, überall**: ein ortsabhängiger Maßstab ist ein Fehler — die Fassung paßt sich an, nicht das Ding. Quellen: `DiceTrayView.DIE_SCALE`, `StampStick` (`LENGTH` × `WIDTH` × `THICK`), `CharmDiskView.SIZE`, `CardPackView` (ein Grundriß für alle Pakete).
- **Ein Würfel wird nie zweimal gezeigt**: liegt er auf der Prägebank, bleibt sein Sitz im Vorrat leer.
- **Bewegungs-Gesetz**: was der SPIELER bewegt, fliegt als Körper im Trage-Bogen ÜBER dem Tisch; was der TISCH liefert, reist als LICHT über die Adern; was er präsentiert oder einzieht, fährt per Hebebühne UNTER ihn. Zahlungen sind Licht; nur der Wett-EINSATZ wird geworfen. Neue Ausnahmen werden hier benannt oder es gibt sie nicht; benannt sind: die Wett-Steuer je Hand (ein Licht-Ticken), Modul-Pakete (der Beutel reißt über der Grube auf), die Wahl nach dem Boss (die Körper steigen durchs Glas der Grube, der gewählte fliegt im Trage-Bogen an seinen Platz neben der Wertung, `_fly_rig_choice`), die gekaufte Patch-Kachel (fliegt als Körper von der Theke an ihre Expansion, `_fly_patch_tile`), die Würfel nach der Hand (heben aus der Grube ab und fliegen im Trage-Bogen auf ihren Sitz im Vorrat, `_fly_dice_home`) und der Topf (Gems rollen als echte Körper aus dem Einlauf in den Filzschacht unter dem Kraftfeld und liegen danach gebacken als MultiMesh; genommen steigen sie durchs Glas und verschmelzen über der Grube zu einem Licht, das sich in drei Felder teilt, dort liegen die Bündel als Haufen echter Körper; vom gewählten reisen Geld und Energie als Licht, Stempel und Seelen fliegen ins Lager, Charms heben ab und erscheinen in ihrem Projektor, Module bleiben zum Stecken in der Grube liegen; die übrigen Haufen fallen durch das Glas in den Abfluß wie Gems beim Fumble).
- **Sichtbar heißt bedienbar**: Bedienung hängt an Sichtbarkeit, nie an der Kamera-Station. Benannte Ausnahmen:
  - THEKE und WERKSTATT (Prägebank, Lager) nehmen Klicks nur an der eigenen Station; aus der Ferne wird der Klick zum Zoom, Hover antwortet überall. Ein Klick auf einen Vorrats-Würfel oder ein Nummernschild legt seinen Block auf die Bank, von außen fährt er dazu an die Werkstatt.
  - Den LADEN verläßt nur FERTIG: steht die Kamera im Laden an der Theke, führen Rechtsklick, Rad, WASD und Klickzonen nicht fort (`_shop_holds_camera`); Fahrten des Systems (Öffnung, Einbau, Patch-Flug, Lexikon) bleiben und kehren zurück.
  - Module umstecken nur an der KOMBINATIONEN-Station (`_part_moves_live`).
  - MODAL sind Titel, Paket-Öffnung, Modul-Einbau, die Wahl nach dem Boss, das Nehmen des Topfs samt Wahl des Bündels und die Wahl der weichenden Patch-Kachel: solange sie stehen, schweigt der Rest.
  - Kombi-Chips: liegt ihre Kombination, wählt ein Klick ihre Würfel; mit Prognose sagt ein Klick vor dem ersten Wurf an (`_try_rig_call_click`). Beides auch von der Grube aus, die Ansage zudem an der KOMBINATIONEN-Station.
- **Das Rad zoomt nur aus der Übersicht** (in die Freikamera); an Stationen steht die Kamera fest, zurück führt der Rechtsklick. An der Werkstatt dreht es den geführten Stempel, am Hub rollt es die Laufwerte, an der Jukebox die Cover.
- **Tisch-Löcher** sind Plätze in `TableScreen` (`PIT_…`, `MAX_PITS` in Skript UND beiden Shadern gleich; stehende Möbel in `PERMANENT_PITS`).
- **Sichtprüfung** bei 1280 × 720; lesbar ist Schrift ab etwa 10 Bildschirm-px an ihrer Station.

### Farben
Jede Wertungsart hat EINE Farbe, überall: Basis cyan (`TableScreen.TRAIL_BASE_COLOR`), Mult gold (`TRAIL_MULT_COLOR`), Krit pink (`CRIT_COLOR`), Geld grün (`CasinoStyle.MONEY`), Energie violett (`CasinoStyle.ENERGY`). Auswahl ist gold, Änderung zum Besseren grün, Verlust und Ungültiges rot, der Topf weiß (Faktor); Gems tragen ihre Ziffer als Farbe: 1 weiß, 2 Saphir (`PotReadoutView.SAPPHIRE`, tiefer und dunkler als die Ansage), 5 Mult-Gold, 10 Krit-Pink, 5000 prismatisch, die Ansage blau (`RigTable.CALL_COLOR`). Jede Stempel-Sorte hat ihre eigene Farbe, an Riegel, Paket und Lager dieselbe.

## Das Spiel in Kürze
Die Regeln bucht `GameRun`; Zahlen stehen als Konstanten dort. Pläne mit Begründung und Offenem in Klammern.

- **Etappe und Boss** (`plan_apparate_und_topf.md`, Entscheidungen in `plan_apparate_und_topf_bau.md` Abschnitt A): eine Etappe sind `LEG_ROUNDS` Runden, danach bietet sich der Boss als Karte in der Grube an (`BossOfferView`). ANNEHMEN startet die Boss-Runde (Ziel `BOSS_GOAL_FACTOR` × Blind, eine Boss-Kondition; der Lohn ist allein seine Einzahlung in den Topf und das Nehmen des Topfs), AUFSCHIEBEN spielt eine weitere Runde, die den Topf weiter füllt, und hebt die Einzahlung des Bosses. `BOSS_COUNT` Bosse sind ein Lauf; auch der letzte zahlt den Topf, danach bietet die Sieg-Karte ENDLOS WEITER (`enter_endless`, `victory_pending`): Bosse ohne Ende, jede Endlos-Etappe k legt k × `ENDLESS_GROWTH_STEP` auf jedes Wachstum. Der Blind wächst beim Eintritt in jede normale Runde (`round_growth`, ohne Endlos `blind_growth`). Was mit dem Lauf wächst, liest `progress_tier()`.
- **Überladung und Topf** (`plan_topf_buendel.md`, `plan_topf_nach_boss.md`): die Balken einer Runde sind nach oben offen, der erste ist der Blind. Eine Runde endet NUR, wenn alle Blöcke gespielt sind (oder am Hand-Deckel einer Boss-Kondition), nie vorher; geschafft zahlt sie `ROUND_CLEAR_MONEY` plus `OVERCHARGE_MONEY` je Balken über dem Blind (`round_income`) und 1 Energie plus 1 je Balken darüber (`round_energy`). In der Boss-Runde zählt jeder Balken über dem Ziel doppelt fürs Geld (`overcharge_weight`); Balken zahlen keine Gems. JEDE genommene Hand zahlt GEMS in den TOPF unter dem Glasboden der Grube (`plan_gems.md`, `pay_hand_gems`): `100·log10(1 + r)` mit r = Handpunkte / Rundenziel (gedeckelt 1e300), × FAKTOR × (1 + Inkrement) × Boss-Gewicht × Zufall 0,9–1,1, mindestens 1. Gems sind EINE Währung, gestückelt in 1-2-5-10 klein, 20-50-100 mittel, 200-500-1000 groß (Größe 94/5/1, `Pot.split`, kein Stück über einem Fünftel der Einzahlung); 5000 prismatisch entsteht nur durch Verschmelzen, das den Topf unter `Pot.GEM_CAP` hält (`fuse`). Jedes Gem ist zufällig einer von drei Schliffen; alle liegen gemischt in EINEM Haufen. Jede geschaffte normale Runde hebt den Faktor um 0,5 bis ×3 (`raise_pot`). Genommen wird NUR nach einem Boss-Sieg: die Gems verschmelzen zu einem Licht, das sich in bis zu drei BÜNDEL gleichen Werts teilt; ihr Budget wächst mit der Wurzel des Werts (`Pot.take_budget`: 1k → $20, 10k → $63, 100k → $200) (`PotBundle`: Kasse, Ware, Hauptgewinn aus legendären Seelen und Charms im Wechsel, keine doppelt, Charms nur in freie Projektoren). Sie liegen als HAUFEN in drei festen Feldern der Grube (links Kasse, Mitte Ware, rechts Hauptgewinn; `PotHeapsBody`), ihr Inhalt steht als Spalte darunter im Hub (`PotBundleView`); ein Klick auf Haufen oder Spalte wählt (`docs/plan_topf_haufen.md`). Ware greift jedes Stück gewichtet unter den bezahlbaren (Module nach Rarität, nie mehr als freie Steckplätze); ein Topf unter dem billigsten Stück Ware zahlt von selbst als Kasse. Der Rest des Budgets bleibt, der Faktor fällt auf ×1. Ein verlorener Boss nimmt den Topf mit. Faktor und Wert zeigt die Zählleiste, eine Messingplatte auf dem Kopf des Gruben-Rahmens (`PotCounterBody`), sonst nichts: weder Stückelungen einzeln noch die nächste Einzahlung; der Hub trägt keinen Topf. Preise des Topfs stehen in `PotBundle` (`POINTS_PER_DOLLAR`, `ENERGY_POINTS`).
- **Fumble**: ein Neuwurf ohne Verbesserung kostet die Hand, den Anteil `fumble_loss()` der Rundenpunkte (nie unter den letzten vollen Balken), die Hälfte der Gems (je Stück zufällig gezogen) und 1,0 Faktor, nie unter ×1 (`book_fumble`).
- **Expansions** (`ExpansionRig`): nach Boss 1 und 2 wählt der Spieler eine von zwei Maschinen (`ExpansionRig.OFFER_COUNT`), die eine Regel ändern (höchstens `ExpansionRig.MAX_OWNED`; `ExpansionChoiceView`, Feld `ExpansionFieldBody`: je eine Maschine links und rechts der Wertung); nach Boss 3 einen von drei Patches ab Selten, nach Boss 4 eine Firmware (beide über `firmware_offers`). Je Expansion fünf Plätze für Patches (`Patch`, fünf Seltenheiten, gleiche addieren sich), gekauft im PATCH-FELD der Theke (ein Patch je Auslage).
- **Vorrat und Blöcke** (`plan_bloecke_neuwurf.md`): 30 feste Würfel, fünf Blöcke zu sechs; Hand k spielt Block k. Der erste Wurf wirft den ganzen Block, ein Neuwurf die ungehaltenen Würfel DESSELBEN Blocks, beliebig oft. Er ist sicher, wenn seine ranghöchste Kombination höher steht oder seine beste mehr Punkte bringt als die liegende, sonst Fumble. Spielen ändert die Ordnung nie; Würfel tauschen nur innerhalb ihres Blocks (`swap_pool`), ganze Blöcke über `swap_blocks`. Die Bank zeigt Reihen, keine Blöcke: nach einem Tausch liegen dort die Würfel, die jetzt in diesen Reihen sitzen.
- **Stempel** (`plan_stempel_riegel.md`, `plan_block_brett.md`): ein `Pack` trägt `stamp` (`BossStamp`: zusammenhängende Form × EINE Wirkung, alle Zellen gleich) und `charges` (1–3; leer brennt er aus). Sorten: Zahlen, Material, Runen, Sonder. Sein Körper ist der RIEGEL `StampStick`.
- **Prägebank** (`PressBenchView`/`PressBenchBody`, `plan_block_brett.md`; Entlader: `plan_entlader_zwei_bloecke.md`): EIN Block liegt auf, der SPIELER wählt ihn (`choose_bench_block`: Block-Leiste neben PRÄGEN, Klick auf Vorrats-Würfel oder Nummernschild; gesperrt nach der Prägung der Runde, die Wahl bleibt über Runden, `bench_blocks()` aus `bench_block`); ein Wechsel schickt das Gesteckte heim. Seine sechs Würfel liegen aufgeklappt als Spalten eines 6 × 6-Bretts, seine Reihe im Vorrat bleibt leer. Vier LESER (`PRESS_READERS`); ein Tipp im Lager steckt, ein Klick aufs Brett heftet, Rechtsklick oder Rad dreht. Je Stempel 1 Ladung; eine Seele gehört dem einen Würfel, auf den sie geklickt wird. Stempel dürfen sich überlappen, gebucht wird alles oder nichts, in Planfolge (`press_plan_error`, `press_preview`, `press_cards`). Das Brett zeigt immer das Ergebnis. EINE Prägung je Runde (`press_allowed`). Mit dem Entlader schaltet die Taste ENTLADEN die ganze Prägung um: jeder Stempel gibt alle Ladungen auf zufällige Stellen, 1 Energie je Stempel (`discharge`, Regeln in `ExpansionRig`).
- **Lager** (`StampStoreView`/`StampStoreBody`): `STORE_CAPACITY` Plätze, unter Brett und Info-Schirm, rechts bündig mit ihm; offene Wahlen und Wetten reservieren. Voll sperrt Kauf und Wette, freie Lieferungen warten (`store_waiting`).
- **Materialien, Runen, Seelen**: Materialien sagen, was eine Seite beim Werten zahlt (unveredelt/veredelt); Runen Echo, Schild, Ernte, wie der Würfel sich über die Zeit verhält. Eine Seele ist eine Karte für EINEN Würfel und ersetzt dessen alte.
- **Pakete**: Stempel-, Seelen- und Modul-Pakete zeigen immer 3 Optionen und erlauben 1 Wahl (`PackChoice`), Güte Standard/Edel/Royal bzw. Seltenheit; sie öffnen SOFORT beim Kauf — Stempel und Seelen als Seite im Hub (`PackChoiceView`, `plan_oeffnung_im_hub.md`), Module über der Grube. Würfel-Pakete gibt es nicht.
- **Theke** (`plan_laden_theke.md`, `ShopController`, `SecretShopView`/`SecretShopBody`): oben das Regal für Geld (Charms, rechts daneben das Patch-Feld mit EINEM Platz, vier Paket-Bahnen `SHOP_PACK_LANES`, Nachschub), zu, solange die Runde läuft, bis zum Kassieren; darunter der Schwarzmarkt für Energie in zwei Schubfächern (`SECRET_BAYS`, ab dem ersten Kassieren), er verkauft immer.
- **Charms** sind Disketten (`CharmDiskView`) in Projektoren (`CharmReaderView`): `START_PROJECTORS` bis `MAX_PROJECTORS`, weitere nur im Schwarzmarkt. **Module** (`ComboPart`) stecken in drei Fächern je Kombi-Chip (`ComboChipView`).
- **Geld und Energie**: das Chip-Tray (`ChipTrayView`) ist eine reine Funktion des Geldes, kein eigener Zustand; mit Overflow darf das Geld bis zum Schuldenrahmen ins Minus (`credit_limit`, `can_afford`). Die Akku-Bank ist `EnergyBankView`; ihr Deckel beginnt bei 10 (`START_ENERGY_ROWS`).

## Wörter: UI ≠ Code

| UI | Code |
|---|---|
| Stempel (Körper: Riegel) | `Pack`, `pack.stamp`, `StampStick` |
| Lager, Leser | `StampStoreView`, `PRESS_READERS` |
| Energie (⚡), nie „Ladung“ | `energy` |
| Ladung (eines Stempels) | `Pack.charges` |
| Blind; Boss-Runde | `quota`/`blind_value`; `in_boss_round`/`is_boss_round()` |
| Boss-Kondition | `DealClause`, `active_clauses` |
| Etappe | `leg`, `leg_round`, `LEG_ROUNDS` |
| Topf; Gems; Wert; Faktor | `Pot` (`run.pot`); `pot.gems` (Stückzahl je Stückelung); `pot.value()`; `pot.factor()`, `pot.keeps` |
| Topf nehmen (nach dem Boss); Bündel | `take_pot(index)`, `pot_payout_pending`; `PotBundle`, `pot_offers` |
| Überladung (Balken) | `stage`, `stages_cleared`, `bars_paid` |
| Expansion; Patch; Firmware | `Expansion`, `ExpansionRig` (`run.rig`); `Patch`; `Patch.is_firmware` |
| Ansage | `announce`, `rig.calls` |
| Entladen | `discharge`, `Expansion.ENTLADER` |
| Block (6 Würfel einer Hand) | `BLOCK_SIZE` |
| Licht-Ader | `LedStripView` |
| Modul | `ComboPart` |
| Seele | `Essence` |
| Gravur, veredelt | `Engraving`, `dope` |
| Diskette, Projektor | `CharmDiskView`, `CharmReaderView` |

Tot im UI: Akt, Leiterbahn (als Karte), Schaltung, Schaltfeld, Löten, Deal, Vertrag, Stresstest, Quota, Punkteziel, Ante, Prägenetz, Serie, Magazin, Reihe und Auszahlen (für den Topf), Kristalle, Stehen lassen, Data-Card, Datenkarte, Dotierung, Bauteil (für Module). Das „Unter der Theke“-Regal heißt im Code `secret_…`.
