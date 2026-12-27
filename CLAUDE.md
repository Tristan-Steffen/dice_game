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
Top-level `Node3D`. Owns exactly one `GameRun`, wires its signals to the UI and drives the round: throw → score → take/reroll → Blind geschafft → Auszahlungs-Seite, die nach einem Boss-Sieg vor „Kassieren“ den Topf an der Grube nimmt (`_pot_payout_hold`) → Laden → „Fertig“ (`_on_shop_closed` → `advance_round`) → Werkstatt (mit wartender Boss-Karte erst die Grube, die Entscheidung fährt nur dann zur Werkstatt, wenn dort ein Stempel zu prägen liegt) → deren FERTIG in die Grube; nach einem Boss-Sieg hält die Wahl der Expansion, nach der letzten Runde der Etappe die Boss-Karte (`_decide_boss`). Views mutate state **only** through `GameRun` methods. It forwards the mouse into the `SubViewport` (`_forward_screen_mouse`; `_screen_forwards_pixel` entscheidet, welchem sichtbaren Fenster ein Pixel gehört). Camera raycasts go through `_ray_pick(pos, mask)`, click zones through `_add_click_zone`; Stationen sind `CameraRig.Mode`.

### Globale Invarianten
- **Buchung vor dem Licht**: `GameRun` bucht zuerst und atomar, die Zeremonie zeigt nur an. Ungültig heißt: nichts gebucht. Die wenigen Zeremonien, die am Einschlag buchen, sind phase-/run-guarded.
- **Endzustand zuerst**: jede Fahrt schreibt erst den fertigen Zustand und fährt dann den Weg dorthin; ein abgebrochener Tween darf nichts schulden. Ein Klick springt ans Ende.
- **EIN idempotenter Schreiber je Körper** (meist `seat(state, hard)`) und EIN harter Aufräum-Pfad (`settle_hard`, in scene_root `_…_hard`), mit Generations- und Lauf-Marken; gerufen u. a. beim Laufwechsel und Rundenbeginn. Abgleiche laufen je Bild als `_sync_…`.
- **ui/ fasst nie Körper an**: Fenster malen bzw. MELDEN Rechtecke und Zustände in Display-Pixeln, scene_root stellt die Körper aus `table/`.
- **EINE Größe je Ding, überall**: ein ortsabhängiger Maßstab ist ein Fehler — die Fassung paßt sich an, nicht das Ding. Quellen: `DiceTrayView.DIE_SCALE`, `StampStick` (`LENGTH` × `WIDTH` × `THICK`), `CharmDiskView.SIZE`, `ComboPartBody.HULL`, `CardPackView` (ein Grundriß für alle Pakete).
- **Ein Würfel wird nie zweimal gezeigt**: liegt er auf der Prägebank, bleibt sein Sitz im Vorrat leer.
- **Bewegungs-Gesetz**: was der SPIELER bewegt, fliegt als Körper im Trage-Bogen ÜBER dem Tisch; was der TISCH liefert, reist als LICHT über die Adern; was er präsentiert oder einzieht, fährt per Hebebühne UNTER ihn. Zahlungen sind Licht, auch Gem-Einsatz, Anteil und Gewinn der Wetten (Einlauf ⇄ Wett-Fassung). Neue Ausnahmen werden hier benannt oder es gibt sie nicht; benannt sind: das verwettete Beute-Stück (steigt aus dem Kanal durchs Glas und fliegt auf die Bühne seiner Wett-Fassung, `_fly_bet_stake`), Modul-Pakete (der Deckel fährt über der Grube ab), die Wahl nach dem Boss (die Körper steigen durchs Glas der Grube, der gewählte fliegt im Trage-Bogen an seinen Platz neben der Wertung, `_fly_rig_choice`), die gekaufte Patch-Kachel (fliegt als Körper von der Theke an ihre Expansion, `_fly_patch_tile`), die Würfel nach der Hand (heben aus der Grube ab und fliegen im Trage-Bogen auf ihren Sitz im Vorrat, `_fly_dice_home`) und der Topf (Gems springen aus dem Einlauf ins Becken in der Mitte, Beute fliegt fertig in den Kanal ringsum und liegt dort; genommen steigt die Beute aufs Glas, die Gems verschmelzen zu einem Licht, das die Gewinne einzeln auswirft; Stempel und Essenzen fliegen ins Lager, Charms erscheinen im Projektor, Chips und Energie werden Licht, eine Powerbank fliegt in die Akku-Bank, Module bleiben zum Stecken in der Grube, der Rest der Gems glimmt im Becken aus; in den Abfluß fällt nur beim Fumble etwas).
- **Sichtbar heißt bedienbar**: Bedienung hängt an Sichtbarkeit, nie an der Kamera-Station. Benannte Ausnahmen:
  - THEKE und WERKSTATT (Prägebank, Lager) nehmen Klicks nur an der eigenen Station; aus der Ferne wird der Klick zum Zoom, Hover antwortet überall. Ein Klick auf einen Vorrats-Würfel oder ein Nummernschild legt seinen Block auf die Bank, von außen fährt er dazu an die Werkstatt.
  - Den LADEN verläßt nur FERTIG: steht die Kamera im Laden an der Theke, führen Rechtsklick (er sperrt Ware), Rad, WASD und Klickzonen nicht fort (`_shop_holds_camera`); Fahrten des Systems (Öffnung, Einbau, Patch-Flug, Charm-Tausch, Lexikon) bleiben und kehren zurück.
  - Module umstecken nur an der KOMBINATIONEN-Station (`_part_moves_live`).
  - MODAL sind Titel, Paket-Öffnung, Modul-Einbau, die Wahl nach dem Boss, das Nehmen des Topfs (ohne Wahl) und die Wahl der weichenden Patch-Kachel oder des weichenden Charms (`_charm_swap`): solange sie stehen, schweigt der Rest.
  - Kombinations-Zeilen: liegt ihre Kombination, wählt ein Klick ihre Würfel; mit Prognose sagt ein Klick vor dem ersten Wurf an (`_try_rig_call_click`). Beides auch von der Grube aus, die Ansage zudem an der KOMBINATIONEN-Station.
- **Das Rad zoomt nur aus der Übersicht** (in die Freikamera); an Stationen steht die Kamera fest, zurück führt der Rechtsklick. An der Werkstatt dreht es den geführten Stempel, am Hub rollt es die Laufwerte, an der Jukebox die Cover.
- **Tisch-Löcher** sind Plätze in `TableScreen` (`PIT_…`, `MAX_PITS` in Skript UND beiden Shadern gleich; stehende Möbel in `PERMANENT_PITS`).
- **Sichtprüfung** bei 1280 × 720; lesbar ist Schrift ab etwa 10 Bildschirm-px an ihrer Station.

### Farben
Jede Wertungsart hat EINE Farbe, überall: Basis cyan (`TableScreen.TRAIL_BASE_COLOR`), Mult gold (`TRAIL_MULT_COLOR`), Krit pink (`CRIT_COLOR`), Geld grün (`CasinoStyle.MONEY`), Energie violett (`CasinoStyle.ENERGY`). Auswahl ist gold, Änderung zum Besseren grün, Verlust und Ungültiges rot, der Topf weiß; Gems tragen ihre Ziffer als Farbe: 1 weiß, 2 Saphir (`PotReadoutView.SAPPHIRE`, tiefer und dunkler als die Ansage), 5 Mult-Gold, 10 Krit-Pink, 5000 prismatisch, die Ansage blau (`RigTable.CALL_COLOR`). SELTENHEIT hat EINE Skala an jeder Ware: Silber, Grün (ungewöhnlich), Blau (selten), Violett (episch), Gold (legendär); Firmware ist orange. Jede Stempel-Sorte hat ihre eigene Farbe, an Riegel, Paket und Lager dieselbe (Zahlen grün, Material pink, Sonder orange).

## Das Spiel in Kürze
Die Regeln bucht `GameRun`; Zahlen stehen als Konstanten dort. Pläne mit Begründung und Offenem in Klammern.

- **Etappe und Boss** (`plan_apparate_und_topf.md`, Entscheidungen in `plan_apparate_und_topf_bau.md` Abschnitt A): eine Etappe sind `LEG_ROUNDS` Runden, danach bietet sich der Boss als Karte in der Grube an (`BossOfferView`). ANNEHMEN startet die Boss-Runde (Ziel `BOSS_GOAL_FACTOR` × Blind, eine Boss-Kondition; Lohn: seine Einzahlung und das Nehmen des Topfs), AUFSCHIEBEN spielt eine weitere Runde, die den Topf weiter füllt; zwei Tasten tragen je einen Deal (`plan_aufschub_deals.md`, `postpone_boss(deal_index)`, gebucht samt Deal): VORSCHUSS legt sofort Gems in den Topf, HEBEL vervielfacht die Gems jeder Hand dieser einen Runde (`round_gem_mult`); mit Cold Storage nur der Vorschuß. `BOSS_COUNT` Bosse sind ein Lauf; auch der letzte zahlt den Topf, danach bietet die Sieg-Karte ENDLOS WEITER (`enter_endless`, `victory_pending`): Bosse ohne Ende, jede Endlos-Etappe k legt k × `ENDLESS_GROWTH_STEP` auf jedes Wachstum. Der Blind wächst beim Eintritt in jede normale Runde (`round_growth`, ohne Endlos `blind_growth`).
- **Überladung und Topf** (`plan_topf_beute.md`, `plan_gems.md`, `plan_ringbus.md`): die Balken einer Runde sind nach oben offen, der erste ist der Blind. Eine Runde endet NUR, wenn alle Blöcke gespielt sind (oder am Hand-Deckel einer Boss-Kondition); geschafft zahlt sie Geld und Energie, mehr je Balken über dem Blind (`round_income`, `round_energy`; Boss-Runde: Geld je Balken doppelt). JEDE genommene Hand zahlt GEMS in den TOPF unter dem Glasboden der Grube (sie häufen sich im Becken in der Mitte; `pay_hand_gems`, Formel in `scripts/core/CLAUDE.md`), in einer Hebel-Runde × HEBEL. Gems: EINE Währung, 1 bis 1000 in drei Größen (`Pot.split`), 5000 prismatisch nur durch Verschmelzen (`fuse`). EINE Preisleiter nach Seltenheit (`PotPrize.PRICES`; Hand-Preis = `HAND_RATE` davon): erreicht eine Hand einen Hand-Preis, wird sie mit `MINT_CHANCE` ein Stück der höchsten bezahlten Stufe (Sofortgewinn) (Stempel, Essenz, Modul, Charm, Geld in Chips, Energie oder episch eine Powerbank) und liegt als BEUTE im Kanal rings um die Gems (`pot.loot`, `PotLootBody`). Genommen wird NUR nach einem Boss-Sieg, ohne Wahl (`take_pot`): die Beute und die GEWINNE (`pot_prizes`, der Wert von oben nach unten zum Topf-Preis); der Rest VERFÄLLT (nur Live-System behält die Gems). Den Wert zeigt die Zählleiste auf dem Gruben-Rahmen (`PotCounterBody`), Preise, heutige Stückzahl, den Weg zum Preis und was zum nächsten Gewinn fehlt die GEWINNTAFEL rechts der Grube (`PotPayTableView`); der Hub trägt keinen Topf.
- **Fumble**: ein Neuwurf ohne Verbesserung kostet die Hand, den Anteil `fumble_loss()` der Rundenpunkte (nie unter den letzten vollen Balken) und einen Preis aus dem Topf, der mit jedem Fumble der Etappe steigt (`leg_fumbles`, `next_fumble_cost`): der n-te nimmt n × `FUMBLE_GEM_STEP` der Gems und n Stücke Beute (Backup mildert; `book_fumble`). Fünf Lampen an der Zählleiste zählen mit, ein Boss-Sieg löscht sie; ein Hebel bleibt stehen.
- **Nebenwetten** (`SideBet`, `plan_wetten_aus_dem_topf.md`): drei Angebote je Laden, Einsatz und Gewinn sprechen die Preisleiter des Topfs. Einsatz: Gems, EIN Stück der Beute oder ein Anteil der Gems jeder Hand; je mehr im Topf liegt, desto bessere Angebote. Gewinne fallen nach der Runde als Beute in den Kanal und liegen bis zum Boss im Risiko. Gesetzt wird auf den Karten in der Grube; die drei FASSUNGEN rechts neben ihr (`BetSocketBody`) halten den Gewinn und zeigen je Wette LÄUFT, GEWONNEN oder VERLOREN bis zur nächsten Auslage. Im Laden nach einem Boss-Sieg ist der Topf leer, es gibt keine Wette (`side_bets_open`).
- **Expansions** (`ExpansionRig`): nach Boss 1 und 2 wählt der Spieler eine von zwei Maschinen (`ExpansionRig.OFFER_COUNT`), die eine Regel ändern (höchstens `MAX_OWNED`; `ExpansionChoiceView`, Feld `ExpansionFieldBody` links und rechts der Wertung); nach Boss 3 einen von drei Patches ab Selten, nach Boss 4 eine Firmware (beide über `firmware_offers`). Je Expansion fünf Plätze für Patches (`Patch`, fünf Seltenheiten, gleiche addieren sich), gekauft im PATCH-FELD der Theke (ein Patch je Auslage).
- **Vorrat und Blöcke** (`plan_bloecke_neuwurf.md`): 24 feste Würfel (`POOL_SIZE`), vier Blöcke zu sechs, also vier Hände je Runde; Hand k spielt Block k. Der erste Wurf wirft den ganzen Block, ein Neuwurf die ungehaltenen Würfel DESSELBEN Blocks, beliebig oft. Er ist sicher, wenn seine ranghöchste Kombination höher steht (auch eine vom Boss gesperrte) oder seine beste mehr Punkte bringt als die liegende, sonst Fumble. Spielen ändert die Ordnung nie; Würfel tauschen nur innerhalb ihres Blocks (`swap_pool`), ganze Blöcke über `swap_blocks`. Die Bank zeigt Reihen, keine Blöcke: nach einem Tausch liegen dort die Würfel, die jetzt in diesen Reihen sitzen.
- **Stempel** (`plan_stempel_riegel.md`, `plan_block_brett.md`, Seltenheit `plan_topf_beute.md`): ein `Pack` trägt `stamp` (`BossStamp`: zusammenhängende Form × EINE Wirkung, alle Zellen gleich), `charges` (1–3; leer brennt er aus) und EINE Seltenheit (`rarity`, gewöhnlich bis legendär; sie wählt Form, Wert, Material-Stufe und Preis nach `BossStamp.NUMBER_RECIPES` bzw. `MATERIAL_RECIPES`). Sorten: Zahlen (drei Phänotypen Normal/Breit/Hoch; je seltener, desto mehr Augen, Zellen und Ladungen), Material, Sonder (feste Seltenheit; dort liegen auch die Faktoren ×2/×4 auf den aktuellen Wert der Seite). Sein Körper ist der RIEGEL `StampStick`, die Seltenheit seine Lampe.
- **Prägebank** (`PressBenchView`/`PressBenchBody`, `plan_block_brett.md`; Entlader: `plan_entlader_zwei_bloecke.md`): EIN Block liegt auf, der SPIELER wählt ihn (`choose_bench_block`, Klick auf Würfel oder Nummernschild im Vorrat; gesperrt nach der Prägung der Runde, die Wahl bleibt über Runden); ein Wechsel schickt das Gesteckte heim. Seine sechs Würfel liegen aufgeklappt als Spalten eines 6 × 6-Bretts. Vier LESER (`PRESS_READERS`); ein Tipp im Lager steckt, ein Klick aufs Brett heftet, Rechtsklick oder Rad dreht. Je Stempel 1 Ladung; eine Essenz gehört dem einen Würfel, auf den sie geklickt wird. Stempel dürfen sich überlappen, gebucht wird alles oder nichts, in Planfolge (`press_plan_error`, `press_preview`, `press_cards`). Das Brett zeigt immer das Ergebnis. EINE Prägung je Runde (`press_allowed`). Mit dem Entlader schaltet die Taste ENTLADEN die ganze Prägung um: jeder Stempel gibt alle Ladungen auf zufällige Stellen, 1 Energie je Stempel (`discharge`, Regeln in `ExpansionRig`).
- **Lager** (`StampStoreView`/`StampStoreBody`): `STORE_CAPACITY` Plätze unter dem Vorrat; offene Wahlen reservieren. Voll sperrt den Kauf, freie Lieferungen warten (`store_waiting`).
- **Materialien** (`plan_material_stufen.md`): sieben (Rubin, Bernstein, Gold, Knochen, Glas, Kupfer, Quarz) sagen, was eine Seite beim Werten zahlt, je in Stufe I–III (`DieMaterial.MAX_LEVEL`) mit eigener Formel (Quarz +1/+2/+3 Auslösungen). Eine Seite trägt EIN Material; dasselbe hebt die Stufe, Fremdes überschreibt. Eine Material-Zelle trägt die Stufe ihrer Seltenheit (I bis III, `BossStamp.MATERIAL_RECIPES`); Heben über `CardStamping.apply_material`. Die Stufe zeigt die Form der obersten Terrasse (Quadrat, Achteck, Kreis); nur die Stufe 3 bewegt sich und glüht.
- **Essenzen**: ein Stempel ändert Seiten, eine Essenz FÜLLT den ganzen Würfel und ersetzt dessen alte. Ihr Körper ist derselbe Riegel mit drei Glasrohren statt des Deckels, auf der Bank eine liegende Ampulle über der Spalte (`EssenceVial`).
- **Pakete** (`plan_paket_magazin.md`): fünf Sorten (Zahlen, Material, Sonder, Essenzen, Module) in vier SELTENHEITEN; außen stehen nur diese beiden. Jedes zeigt 3 Optionen und erlaubt 1 Wahl (`PackChoice`). Zahlen und Material: alle drei in der Seltenheit des Pakets, mit `STEP_UP_CHANCE` eine eine Stufe höher; Zahlen je ein Normal, Breit, Hoch, Material drei verschiedene. Sonder (ab selten), Essenzen, Module (bis episch): eine sicher in dieser Seltenheit, die übrigen höchstens. Sie öffnen SOFORT beim Kauf — Stempel und Essenzen als Seite im Hub (`PackChoiceView`, `plan_oeffnung_im_hub.md`), Module über der Grube.
- **Theke** (`plan_laden_theke.md`, `ShopController`, `SecretShopView`/`SecretShopBody`): oben das Regal für Geld (Charms, rechts daneben das Patch-Feld mit EINEM Platz, vier Paket-Bahnen `SHOP_PACK_LANES`: Zahlen, Material oder Sonder, Essenzen, Module, Nachschub), zu, solange die Runde läuft, bis zum Kassieren; darunter der Schwarzmarkt für Energie in zwei Schubfächern (`SECRET_BAYS`, ab dem ersten Kassieren) und dem BOSS-FACH, das der erste Boss-Sieg mit einem Projektor öffnet; er verkauft immer. Die LADENSTUFE (`shop_tier()`) folgt den geschlagenen Bossen, jeder schaltet etwas frei. Ein Rechtsklick SPERRT eine Ware des Regals (übersteht Nachschub und Besuche bis zum Kauf), die Taste sperrt alle. Am vollen Dock ist ein Charm-Kauf ein TAUSCH: der Spieler wählt, welcher weicht, dessen Verkaufswert geht vom Preis ab (`swap_charm`).
- **Charms** sind Disketten (`CharmDiskView`) in Projektoren (`CharmReaderView`): `START_PROJECTORS` bis `MAX_PROJECTORS`, weitere nur im Schwarzmarkt.
- **Kombinations-Reihen und Module** (`plan_kombi_reihen.md`, `ComboRows`, `ComboRowView`): die zwölf Kombinationen liegen nach Seltenheit in vier Reihen zu dritt; die drei einer Reihe teilen sich ihre Steckplätze (5, 4, 3, 2 von der seltensten zur häufigsten), Grundwert und Wachstum bleiben je Kombination. Zwei gleiche MODULE (`ComboPart`) gleicher Stufe VERSCHMELZEN beim Einbau oder Umstecken zur nächsten (bis III); Laden, Topf und Wetten geben nur Stufe I, Schwarzmarkt-Module haben keine.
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
| Topf; Gems; Wert | `Pot` (`run.pot`); `pot.gems` (Stückzahl je Stückelung); `pot.value()` |
| Vorschuß; Hebel (Deals beim Aufschieben) | `DEAL_ADVANCE`; `DEAL_LEVER`, `round_gem_mult`; `boss_deals()`, `last_deal` |
| Fassung (einer Wette) | `BetSocketBody`, `SideBetPanel.socket_state` |
| Einsatz (Gems, Beute, Anteil); Powerbank | `SideBet.Stake`, `is_share`; `PotPrize.ITEM_POWERBANK` |
| Topf nehmen; Beute; Gewinn; Gewinntafel | `take_pot()`, `pot_payout_pending`; `pot.loot`; `PotPrize`, `pot_prizes`; `PotPayTableView` |
| Sofortgewinn (eine Hand wird ein Stück) | `minted`, `MINT_CHANCE` |
| Überladung (Balken) | `stage`, `stages_cleared`, `bars_paid` |
| Expansion; Patch; Firmware | `Expansion`, `ExpansionRig` (`run.rig`); `Patch`; `Patch.is_firmware` |
| Ansage | `announce`, `rig.calls` |
| Entladen | `discharge`, `Expansion.ENTLADER` |
| Block (6 Würfel einer Hand) | `BLOCK_SIZE` |
| Licht-Ader | `LedStripView` |
| Modul; Stufe; Verschmelzen | `ComboPart`; `level`; `merges_with`, `merged`, `merge_result` |
| Reihe (der Kombinationen; „Reihe 4“ ist die seltenste) | `ComboRows`, Index 0 = „Reihe 4“ |
| Essenz (Körper: Drilling, Ampulle) | `Essence`, `soul_…`; `StampStick.is_vial`, `EssenceVial` |
| Gravur; Stufe (I–III) eines Materials | `Engraving`; `levels`, `raise` |
| Diskette, Projektor | `CharmDiskView`, `CharmReaderView` |

Tot im UI: Seele, Standard, Edel und Royal (Pakete tragen Seltenheiten), Akt, Leiterbahn (als Karte), Schaltung, Schaltfeld, Löten, Deal, Faktor (für den Topf), Vertrag, Stresstest, Quota, Punkteziel, Ante, Prägenetz, Serie, Magazin, Reihe und Auszahlen (für den Topf), Bündel, Haufen (für Topf-Stücke), Kasse, Ware und Hauptgewinn (als Topf-Wörter), Kristalle, Stehen lassen, Data-Card, Datenkarte, Dotierung, Veredelung, veredelt, Rune, Schild und Ernte (als Runen), Vakuum, Bauteil (für Module), Groß und Kolossal (für Stempel; ihre Güte-Achse ist die Seltenheit). Das „Unter der Theke“-Regal heißt im Code `secret_…`.
