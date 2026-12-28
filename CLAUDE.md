# CLAUDE.md

## Project

**Fumble** — a Balatro-like 3D dice roguelike built in **Godot 4.7** (`gl_compatibility` renderer, Jolt physics). Code comments and in-game text are in **German**; identifiers are a mix. The whole game plays on a single table surface at world **Y = 0**, viewed as a "casino table screen": 2D UI is rendered into a `SubViewport` and displayed on a mesh. The table is a craps tub (`TableBodyView`) around a deck that is a routed PCB (`PcbDeckView`, baked once by `TableScreen.bake_deck`; light traces are `LedStripView`, the packets on them `TracePulseView`).

**Comments:** the necessary minimum — short German one-liners that state a non-obvious rule, constraint, or design decision. Never restate the code or a `description` string, no narrative blocks, no "siehe X" chains.

## Commands

The Godot binary lives outside the repo at `E:/Godot/Godot_v4.7-stable_win64_console.exe` (use the `_console` build so stdout/stderr are captured).

```bash
# Full test suite (GUT, exit code non-zero on failure). --fixed-fps 60 entkoppelt die Frames von der Echtzeit.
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

- **Jeder Godot-Lauf endet von selbst**: jede Probe und jeder Boot trägt `--quit-after N` (eine abgestürzte Probe lebt sonst weiter), läuft im VORDERGRUND mit gesetztem `timeout` (Suite 600 s, Probe 120 s). `run_in_background` und `sleep`-Polling auf Logdateien sind für Godot verboten.
- **Nie zwei Godot-Prozesse zugleich** — einer lastet die Maschine aus.
- **Erzeugte Bilder** gehören nach `E:/Generated Images/Fumble/<Lauf>/`, nie ins Repo; nur der Gewinner kommt nach `assets/`.
- CI (`.github/workflows/tests.yml`) fährt dieselbe Suite auf Linux in zwei Matrix-Jobs (`test/unit`, `test/integration`).

## Arbeitsweise
- **Delegiert wird nur bei echten FEATURE-WELLEN** (neue Mechanik, mehrere Subsysteme) — dann Plan-Datei in `docs/` + Opus-Subagent. Kleine Änderungen macht die Session selbst, ohne Plan-Dokument.
- **Getestet wird EINMAL AM ENDE**: währenddessen nur einzelne Skripte per `-gselect`, dann ein voller Suiten-Pass vor dem Commit; ein zweiter nur nach einem echten Fehlschlag. Jeder Agenten-Brief sagt das samt den Lauf-Regeln oben.
- **Der Balance-Simulator (`tools/sim/`) läuft nur auf ausdrückliche Ansage des Nutzers** — nie von selbst zum Kalibrieren, auch nicht in Agenten-Briefen. Neue Zahlen werden geschätzt und als ungemessen genannt.
- **Vor jeder Erfolgsmeldung** das Log mit `Ignoring|Parse Error` greppen: GUT überspringt kaputte Skripte still.
- **Tests parsen `scene_root.gd` nie** — nach Änderungen daran einmal headless booten. GUT-Eigenheiten: `test/CLAUDE.md`.
- Kennfarben-Aufnahmen, Pixel-A/B und Frame-Serien nur zur Artefakt-Jagd.

### Pflege dieser Dateien
- **Ändert sich etwas, wird sein Absatz UMGESCHRIEBEN** — nie ein neuer Punkt angehängt, der einen alten für „Geschichte“ erklärt. Gestorbenes wird gelöscht; Git und die Pläne unter `docs/` bewahren es.
- Hier steht nur, was JEDE Session braucht (Ziel: unter 20 KB). Details eines Subsystems gehören in die CLAUDE.md seines Ordners, gemessene Pixel und Herleitungen in den Plan, Zahlen in die Konstante.
- Widerspricht eine Datei dem CODE, gilt der Code, die Datei wird im selben Zug berichtigt. Alter Wortlaut: `docs/archive/`, größtenteils überholt.

## Architecture

### Layered `scripts/` — the folder IS the dependency rule
`core/` and `data/` must not import from folders below them. New scripts are placed by layer, not by feature:

- **`data/`** — reine `Resource`-Records; jede Id als `const`-String (single source of truth).
- **`core/`** — pure Logik, **keine Nodes** (`RefCounted`/static): Scoring, Effekt-Auflösung, `GameRun`, Energie.
- **`dice/`** — der physische Würfel: Physik, Builder, Face-Display, Trays, das Aufklappen (`DieBloom`).
- **`table/`** — 3D-Körper, Kamera und das Tisch-Display samt Bühnenmaschinerie und Licht-Routing.
- **`ui/`** — 2D-Fenster und Styling im Tisch-Display.

Jeder Ordner hat eine eigene CLAUDE.md. Wer ein Subsystem anfaßt, liest zuerst dessen Abschnitt dort; Rechtecke und Texte stehen in `ui/`, die Körper dazu in `table/`.

### `scene_root.gd` — the single coordinator
Top-level `Node3D`. Owns exactly one `GameRun`, wires its signals to the UI and drives the stage (`#region DIE ETAPPE`): Eröffnungsladen → „Fertig“ (`_on_shop_closed`; zur Werkstatt, wenn dort ein Stempel zu prägen liegt) → `_start_stage` → je Hand Block wählen → werfen → NEHMEN → Balken wählen (`Phase.ASSIGN`) → unter SEINEN Regeln buchen und zählen (`_take_hand`) → Licht in den Balken, je voller Abschnitt sein Stück (`_play_assignments`) → neue Regel, falls fällig (`_on_rule_chosen`) → letzte Hand oder BEENDEN (`_press_finish`) → `_on_stage_won`: Etappenende-Charms, Beute (`_pot_payout_hold`), Kassieren → Laden. Die Buchungs-Reihenfolge ist die von `RoundEngine`. Views mutate state **only** through `GameRun`. It forwards the mouse into the `SubViewport` (`_forward_screen_mouse`; `_screen_forwards_pixel` entscheidet, welchem sichtbaren Fenster ein Pixel gehört). Camera raycasts go through `_ray_pick(pos, mask)`, click zones through `_add_click_zone`; Stationen sind `CameraRig.Mode`.

### Globale Invarianten
- **Buchung vor dem Licht**: `GameRun` bucht zuerst und atomar, die Zeremonie zeigt nur an. Ungültig heißt: nichts gebucht. Was am Einschlag bucht, ist phase-/run-guarded.
- **Endzustand zuerst**: jede Fahrt schreibt erst den fertigen Zustand und fährt dann den Weg dorthin; ein abgebrochener Tween darf nichts schulden. Ein Klick springt ans Ende.
- **EIN idempotenter Schreiber je Körper** (meist `seat(state, hard)`) und EIN harter Aufräum-Pfad (`settle_hard`, in scene_root `_…_hard`), mit Generations- und Lauf-Marken; gerufen u. a. beim Laufwechsel und Etappenbeginn. Abgleiche laufen je Bild als `_sync_…`.
- **ui/ fasst nie Körper an**: Fenster malen bzw. MELDEN Rechtecke und Zustände in Display-Pixeln, scene_root stellt die Körper aus `table/`.
- **EINE Größe je Ding, überall**: ein ortsabhängiger Maßstab ist ein Fehler — die Fassung paßt sich an, nicht das Ding. Quellen: `DiceTrayView.DIE_SCALE`, `StampStick` (`LENGTH` × `WIDTH` × `THICK`), `CharmDiskView.SIZE`, `ComboPartBody.HULL`, `CardPackView` (ein Grundriß für alle Pakete).
- **Ein Würfel wird nie zweimal gezeigt**: liegt er auf der Prägebank, bleibt sein Sitz im Vorrat leer.
- **Bewegungs-Gesetz**: was der SPIELER bewegt, fliegt als Körper im Trage-Bogen ÜBER dem Tisch; was der TISCH liefert, reist als LICHT über die Adern (Punkte zum Balken, Geld, Energie); was er präsentiert oder einzieht, fährt per Hebebühne UNTER ihn. Neue Ausnahmen werden hier benannt oder es gibt sie nicht; benannt sind: Modul-Pakete (der Deckel fährt über der Grube ab), die Würfel nach der Hand (fliegen im Trage-Bogen auf ihren Sitz im Vorrat, `_fly_dice_home`) und die Beute (ihr Rohling rutscht unter dem Tisch aus der Wanne durch den Einlauf auf den Grubenboden und verwandelt sich dort; am Etappenende steigt sie aufs Glas, dann fliegt jedes Stück an seinen Platz, Chips und Energie werden Licht; in den Abfluß fällt nur beim Fumble etwas). Geparkt mit Wetten und Expansions: `_fly_bet_stake`, `_fly_rig_choice`, `_fly_patch_tile`.
- **Sichtbar heißt bedienbar**: Bedienung hängt an Sichtbarkeit, nie an der Kamera-Station. Benannte Ausnahmen:
  - Solange die Wahl des Balkens offen ist oder Punkte reisen (`Phase.ASSIGN`, `_assign_running`), antworten nur Hover, Kamera und die Balken; ein Klick überspringt das Licht. Balken und Block-Wähler nehmen Klicks von Grube, Übersicht und Wertung; der erste Klick auf einen Balken ist NEHMEN, der zweite bucht. Rechtsklick nimmt diese Wahl und die Rückfrage vor dem BEENDEN zurück.
  - Ist eine Regel fällig (`rule_choice()`), ruhen WÜRFELN und Block-Wahl, bis sie am Balken gewählt ist; BEENDEN geht auch dann.
  - THEKE und WERKSTATT (Prägebank, Lager) nehmen Klicks nur an der eigenen Station; aus der Ferne wird der Klick zum Zoom, Hover antwortet überall. Ein Klick auf einen Vorrats-Würfel oder ein Nummernschild legt seinen Block auf die Bank, von außen fährt er dazu an die Werkstatt.
  - Den LADEN verläßt nur FERTIG: steht die Kamera im Laden an der Theke, führen Rechtsklick (er sperrt Ware), Rad, WASD und Klickzonen nicht fort (`_shop_holds_camera`); Fahrten des Systems (Öffnung, Einbau, Charm-Tausch, Lexikon) bleiben und kehren zurück.
  - Module umstecken nur an der KOMBINATIONEN-Station (`_part_moves_live`).
  - MODAL sind Titel, Paket-Öffnung, Modul-Einbau, das Nehmen der Beute (ohne Wahl) und die Wahl des weichenden Charms (`_charm_swap`): solange sie stehen, schweigt der Rest.
  - Kombinations-Zeilen: liegt ihre Kombination, wählt ein Klick ihre Würfel, auch von der Grube aus.
- **Das Rad zoomt nur aus der Übersicht** (in die Freikamera); an Stationen steht die Kamera fest, zurück führt der Rechtsklick. An der Werkstatt dreht es den geführten Stempel, an der Jukebox die Cover.
- **Tisch-Löcher** sind Plätze in `TableScreen` (`PIT_…`, `MAX_PITS` in Skript UND beiden Shadern gleich; stehende Möbel in `PERMANENT_PITS`).
- **Sichtprüfung** bei 1280 × 720; lesbar ist Schrift ab etwa 10 Bildschirm-px an ihrer Station.

### Farben
Jede Wertungsart hat EINE Farbe, überall: Basis cyan (`TableScreen.TRAIL_BASE_COLOR`), Mult gold (`TRAIL_MULT_COLOR`), Krit pink (`CRIT_COLOR`), Geld grün (`CasinoStyle.MONEY`), Energie violett (`CasinoStyle.ENERGY`). Auswahl ist gold, Änderung zum Besseren grün, Verlust und Ungültiges rot. Balken füllen cyan bis gold, Regeln orange und gebrochen rot (`RuleGlyph`). SELTENHEIT hat EINE Skala an jeder Ware: Silber, Grün (ungewöhnlich), Blau (selten), Violett (episch), Gold (legendär). Jede Stempel-Sorte hat ihre eigene Farbe, an Riegel, Paket und Lager dieselbe (Zahlen grün, Material pink, Sonder orange).

## Das Spiel in Kürze
Die Regeln bucht `GameRun`; Zahlen stehen als Konstanten dort. Pläne mit Begründung und Offenem in Klammern.

- **Etappe** (`plan_ziel_und_seltenheit.md`, Beute: `plan_beute_unter_dem_balken.md`; Balken: `plan_endlose_balken.md`, Blöcke: `plan_etappe_drei_balken.md`): fünf BLÖCKE (`BLOCK_COUNT`) zu sechs Würfeln, jeder spielt höchstens zweimal (`USES_PER_BLOCK`), also 10 Hände. Vor jeder Hand wählt der Spieler den Block (`BlockPickerBody` oder die Reihe im Vorrat), nach dem NEHMEN den EINEN Balken, der sie wertet und die Punkte bekommt. Über der Grube liegen drei endlose BALKEN. Nur die MITTE zahlt: je Abschnitt ein Stück BEUTE. Seine ART (`KIND_WEIGHTS`: Chips, Energie, Stempel, Module, Essenzen) liegt vorher als ROHLING in der Wanne unter dem Abschnitt, Seltenheit und Inhalt werden beim Verdienen gewürfelt und zeigen sich in der Grube; der letzte Abschnitt ist der große: ZWEI Stücke seiner Art, jedes für sich gewürfelt und mindestens selten. Die Seiten haben keine Abschnitte und wirken nur, wenn sie ganz voll werden: rechts steigt die AUFSTIEGSCHANCE (`rise_chance`: jedes Stück beginnt gewöhnlich und steigt, solange der Wurf gelingt), links die MENGE (`AMOUNT_STEP` Chance je Stück auf ein Doppel); es gilt der Stand beim Verdienen. Ein voller Balken beginnt neu und länger, die Mitte höchstens mit `MAX_SECTIONS` Abschnitten; Überschuß verfällt an der Grenze des Durchgangs. Würfel tauschen nur innerhalb ihres Blocks (`swap_pool`).
- **Takt der Wirkungen**: „erste Hand“ ist die erste der Etappe UND die erste an der Mitte unter einer Regel (`first_hand(bar)`), „letzter Einsatz“ die letzte Hand seines Blocks (`last_use()`); was sich über Hände aufsummiert, zählt nur die desselben Blocks (`block_mark`). Ohne Regel geparkt: `GameRun.PARKED_CHARMS`.
- **Ziel und Regeln**: das ZIEL (`quota`) sagt, wie oft die Mitte voll werden muß. Erreicht SICHERT es die Etappe, gewonnen ist sie mit der letzten Hand oder mit BEENDEN (auf der Taste NEHMEN, solange keine Hand liegt; bleiben Hände, fragt die Grube einmal nach). Verloren (`lost_reason`) ist nur, wer vorher ohne Hand dasteht; der Balken warnt vor der Wahl. Jeder volle Durchgang bringt seinem Balken, auch der Mitte, EINE Regel mehr (`BarRule`), der Spieler wählt sie aus zweien am Balken; vorher sagt nichts, welche kommen. Sie gilt nur dort und nur beim Werten: Würfel zählen nicht (sie liegen abgedunkelt), oder die Hand ist 0 wert. Solange das Ziel offen ist, bekommt die Mitte keine Regel der Gruppe BLOCK.
- **Lauf**: Eröffnungsladen → `STAGE_COUNT` Etappen → Sieg-Karte, von dort ENDLOS WEITER (`enter_endless`; jede Endlos-Etappe legt `ENDLESS_GROWTH_STEP` aufs Wachstum). Laden, Schwarzmarkt und Werkstatt sind während der Etappe zu.
- **Beute** (`Pot`, `PotPrize`, `StageRewards`): in der Grube liegt nur, was die Mitte verdient hat (`pot.loot`, `PotLootBody`); was noch unter dem Balken liegt (`BarWareBody`), ist vor dem Fumble sicher. Sie gehört dem Spieler erst am Etappenende, dann geht alles ohne Wahl an seinen Platz (`take_pot`); was keinen findet, zahlt seinen Ladenpreis. Rechts der Grube steht die CHANCENTAFEL (`RarityOddsView`) mit den vier Seltenheiten in Prozent.
- **Fumble**: ein Neuwurf ohne Verbesserung (weder ranghöhere Kombination noch mehr Punkte) kostet die Hand samt Einsatz und beim n-ten Fumble der Etappe n zufällige Stücke Beute (`stage_fumbles`, `next_fumble_cost`); liegt nichts, nur die Hand. Punkte in den Balken bleiben, eine gesicherte Etappe auch: ihr letzter Fumble gewinnt sie. Fünf Lampen auf dem Rahmen der Grube zählen mit (`PitRailBody`).
- **GEPARKT** hinter Schaltern, nicht gelöscht: Nebenwetten (`SideBet.ENABLED`, `plan_wetten_aus_dem_topf.md`) und Expansions samt Patches, Firmware, Ansage und Entlader (`ExpansionRig.ENABLED`). Ihre Wege fragen den Schalter; Einzelheiten in `scripts/core/CLAUDE.md`.
- **Stempel** (`plan_stempel_riegel.md`, `plan_block_brett.md`): ein `Pack` trägt `stamp` (`BossStamp`: zusammenhängende Form × EINE Wirkung, alle Zellen gleich), `charges` (1–3; leer brennt er aus) und EINE Seltenheit (`rarity`; sie wählt Form, Wert, Material-Stufe und Preis, Rezepte in `scripts/data/CLAUDE.md`). Sorten: Zahlen (Normal, Breit, Hoch), Material, Sonder (feste Seltenheit; dort auch die Faktoren ×2/×4). Sein Körper ist der RIEGEL `StampStick`, die Seltenheit seine Lampe.
- **Prägebank** (`PressBenchView`/`PressBenchBody`, `plan_block_brett.md`): EIN Block liegt auf, der SPIELER wählt ihn (`choose_bench_block`, Klick auf Würfel oder Nummernschild im Vorrat; frei, solange der Laden offen ist); ein Wechsel schickt das Gesteckte heim. Seine sechs Würfel liegen aufgeklappt als Spalten eines 6 × 6-Bretts. Vier LESER (`PRESS_READERS`); ein Tipp im Lager steckt, ein Klick aufs Brett heftet, Rechtsklick oder Rad dreht. Je Stempel 1 Ladung, eine Essenz gehört EINEM Würfel. Gebucht wird alles oder nichts, in Planfolge (`press_cards`); das Brett zeigt immer das Ergebnis. Jeder Block nimmt EINE Prägung je Besuch, im Eröffnungsladen wie nach jedem Kampf (`pressed_blocks`, `block_pressable`); ein geprägter steht im Vorrat dunkel.
- **Lager** (`StampStoreView`/`StampStoreBody`): `STORE_CAPACITY` Plätze unter dem Vorrat; offene Wahlen reservieren. Voll sperrt den Kauf, freie Lieferungen warten (`store_waiting`).
- **Materialien** (`plan_material_stufen.md`): sieben (Rubin, Bernstein, Gold, Knochen, Glas, Kupfer, Quarz) sagen, was eine Seite beim Werten zahlt, je in Stufe I–III (`DieMaterial.MAX_LEVEL`). Eine Seite trägt EIN Material; dasselbe hebt die Stufe, Fremdes überschreibt (`CardStamping.apply_material`). Die Stufe zeigt die Form der obersten Terrasse (Quadrat, Achteck, Kreis); nur Stufe III bewegt sich und glüht.
- **Essenzen**: ein Stempel ändert Seiten, eine Essenz FÜLLT den ganzen Würfel und ersetzt dessen alte. Ihr Körper ist der Riegel mit drei Glasrohren, auf der Bank eine Ampulle über der Spalte (`EssenceVial`).
- **Pakete** (`plan_paket_magazin.md`): fünf Sorten (Zahlen, Material, Sonder, Essenzen, Module) in vier SELTENHEITEN; außen stehen nur diese beiden. Jedes zeigt 3 Optionen und erlaubt 1 Wahl (`PackChoice`). Zahlen und Material: alle drei in der Seltenheit des Pakets (mit `STEP_UP_CHANCE` eine höher), je ein Normal, Breit, Hoch bzw. drei verschiedene Materialien; die übrigen Sorten: eine sicher in dieser Seltenheit, die anderen höchstens. Sie öffnen SOFORT beim Kauf: Stempel und Essenzen als Seite im Hub (`PackChoiceView`), Module über der Grube.
- **Theke** (`plan_laden_theke.md`, `ShopController`, `SecretShopView`/`SecretShopBody`): offen vor Etappe 1 und nach jeder gewonnenen. Oben das Regal für Geld (vier Charms, vier Paket-Bahnen `SHOP_PACK_LANES`, Nachschub, der erste je Besuch gratis), darunter der Schwarzmarkt für Energie in zwei Schubfächern (`SECRET_BAYS`) und dem TRESOR, den die erste gewonnene Etappe mit einem Projektor öffnet. Die LADENSTUFE (`shop_tier()`) steigt je gewonnener Etappe um `SHOP_TIERS_PER_STAGE`. Ein Rechtsklick SPERRT eine Ware des Regals (bis zum Kauf), die Taste sperrt alle. Am vollen Dock ist ein Charm-Kauf ein TAUSCH: der Spieler wählt, welcher weicht, dessen Verkaufswert geht vom Preis ab (`swap_charm`).
- **Charms** sind Disketten (`CharmDiskView`) in Projektoren (`CharmReaderView`): `START_PROJECTORS` bis `MAX_PROJECTORS`, weitere nur im Schwarzmarkt.
- **Kombinations-Reihen und Module** (`plan_kombi_reihen.md`, `ComboRows`, `ComboRowView`): die zwölf Kombinationen liegen nach Seltenheit in vier Reihen zu dritt; die drei einer Reihe teilen sich ihre Steckplätze (5, 4, 3, 2 von der seltensten zur häufigsten), Grundwert und Wachstum bleiben je Kombination. Zwei gleiche MODULE (`ComboPart`) gleicher Stufe VERSCHMELZEN beim Einbau oder Umstecken zur nächsten (bis III); Laden und Beute geben Stufe I, der große Abschnitt der Mitte Stufe II, Schwarzmarkt-Module haben keine.
- **Geld und Energie**: das Chip-Tray (`ChipTrayView`) ist eine reine Funktion des Geldes. Die Akku-Bank ist `EnergyBankView`; ihr Deckel beginnt bei 20 (`START_ENERGY_ROWS`).

## Wörter: UI ≠ Code

| UI | Code |
|---|---|
| Stempel (Körper: Riegel) | `Pack`, `pack.stamp`, `StampStick` |
| Lager, Leser | `StampStoreView`, `PRESS_READERS` |
| Energie (⚡), nie „Ladung“ | `energy` |
| Ladung (eines Stempels) | `Pack.charges` |
| Etappe | `Stage` (`run.stage`), `stage_number`, `stage_state()` |
| Balken: Menge, Mitte, Seltenheit | `stage.bars[i]`: `Stage.AMOUNT`, `CENTER`, `RARITY` |
| Abschnitt (nur Mitte); Länge eines Balkens; Durchgang; Ziel | `sections`; `units`; `runs`; `quota`, `quota_done` |
| Rohling; Wanne (unter der Mitte) | `LootBlank`; `BarWareBody`, `PIT_BAR` |
| Aufstieg; Doppel; Art (eines Abschnitts) | `rise_chance`, `odds`; `amount_chance`, `extra`; `kinds`, `roll_kinds` |
| Block; Einsatz; Hand | `BLOCK_SIZE`; `block_uses`, `USES_PER_BLOCK`; `hands_left()` |
| gesichert; Beenden | `secured()`; `finish_stage()` |
| Regel (eines Balkens); neue Regel wählen | `BarRule`, `bar["rules"]`; `choose_rule` |
| Beute (in der Grube) | `run.pot` (`Pot`), `pot.loot`; `take_pot()`, `pot_payout_pending`; `PotPrize`; Körper `PotFloorBody`, `PotLootBody` |
| Chancentafel | `RarityOddsView`, `odds_window` |
| Tresor (Fach im Schwarzmarkt) | `_open_vault`, `SecretShopView.VAULT_NAME` |
| Powerbank | `PotPrize.ITEM_POWERBANK` |
| Licht-Ader | `LedStripView` |
| Modul; Stufe; Verschmelzen | `ComboPart`; `level`; `merges_with`, `merged`, `merge_result` |
| Reihe (der Kombinationen; „Reihe 4“ ist die seltenste) | `ComboRows`, Index 0 = „Reihe 4“ |
| Essenz (Körper: Drilling, Ampulle) | `Essence`, `soul_…`; `StampStick.is_vial`, `EssenceVial` |
| Gravur; Stufe (I–III) eines Materials | `Engraving`; `levels`, `raise` |
| Diskette, Projektor | `CharmDiskView`, `CharmReaderView` |

Tot im UI: Boss, Bosskampf, Boss-Fach, Boss rufen, Gem, Topf, Hebung, Gewinn (als Topf-Wort), Gewinntafel, Sofortgewinn, Zählleiste, Kondition, Runde, Blind, Boss-Runde, Überladung, Aufschieben, Vorschuß, Hebel, Seele, Standard, Edel und Royal (Pakete tragen Seltenheiten), Akt, Leiterbahn (als Karte), Schaltung, Schaltfeld, Löten, Deal, Faktor, Vertrag, Stresstest, Quota, Punkteziel, Ante, Prägenetz, Serie, Magazin, Reihe und Auszahlen (für die Beute), Bündel, Haufen, Kasse, Ware und Hauptgewinn (für die Beute), Kristalle, Stehen lassen, Data-Card, Datenkarte, Dotierung, Veredelung, veredelt, Rune, Schild und Ernte (als Runen), Vakuum, Bauteil (für Module), Groß und Kolossal (für Stempel; ihre Güte-Achse ist die Seltenheit). Das „Unter der Theke“-Regal heißt im Code `secret_…`.
