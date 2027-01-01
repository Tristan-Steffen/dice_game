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
Top-level `Node3D`. Owns exactly one `GameRun`, wires its signals to the UI and drives the stage (`#region DIE ETAPPE`): Eröffnungsladen → „Fertig“ (`_on_shop_closed`: nur eine Fahrt, zur Werkstatt, wenn dort ein Stempel zu prägen liegt, sonst zur Grube) → BEGINNEN an der Grube (`_start_stage`) → je Hand Block wählen → werfen → NEHMEN: je Balken werten und einfrieren (`_takes`), dann zählen (`_count_hand`) → Balken wählen (`Phase.ASSIGN`) → unter SEINEN Regeln buchen (`_take_hand`) → Licht in den Balken, je voller Abschnitt sein Stück, Level für Level (`_play_assignments`) → letzte Hand oder BEENDEN (`_press_finish`) → `_on_stage_won`: Etappenende-Charms, Beute (`_pot_payout_hold`), ihre Module an der Grube stecken (`_part_payout_hold`), Kassieren → Wechsel des Viertels (`_quarter_hold`) → Laden. Jedes Ende des Laufs bucht `_book_run_end` (verfehlt, aufgegeben, Fenster zu); danach führt `_finish_run` zur Karte NEUER LAUF. Die Buchungs-Reihenfolge ist die von `RoundEngine`. Views mutate state **only** through `GameRun`. It forwards the mouse into the `SubViewport` (`_forward_screen_mouse`; `_screen_forwards_pixel` entscheidet, welchem sichtbaren Fenster ein Pixel gehört). Camera raycasts go through `_ray_pick(pos, mask)`, click zones through `_add_click_zone`; Stationen sind `CameraRig.Mode`.

### Globale Invarianten
- **Buchung vor dem Licht**: `GameRun` bucht zuerst und atomar, die Zeremonie zeigt nur an. Ungültig heißt: nichts gebucht. Was am Einschlag bucht, ist phase-/run-guarded.
- **Endzustand zuerst**: jede Fahrt schreibt erst den fertigen Zustand und fährt dann den Weg dorthin; ein abgebrochener Tween darf nichts schulden. Ein Klick springt ans Ende.
- **EIN idempotenter Schreiber je Körper** (meist `seat(state, hard)`) und EIN harter Aufräum-Pfad (`settle_hard`, in scene_root `_…_hard`), mit Generations- und Lauf-Marken; gerufen u. a. beim Laufwechsel und Etappenbeginn. Abgleiche laufen je Bild als `_sync_…`.
- **ui/ fasst nie Körper an**: Fenster malen bzw. MELDEN Rechtecke und Zustände in Display-Pixeln, scene_root stellt die Körper aus `table/`.
- **EINE Größe je Ding, überall**: ein ortsabhängiger Maßstab ist ein Fehler — die Fassung paßt sich an, nicht das Ding. Quellen: `DiceTrayView.DIE_SCALE`, `StampStick` (`LENGTH` × `WIDTH` × `THICK`), `CharmDiskView.SIZE`, `ComboPartBody.HULL`, `CardPackView` (ein Grundriß für alle Pakete).
- **Ein Würfel wird nie zweimal gezeigt**: liegt er auf der Prägebank, bleibt sein Sitz im Vorrat leer.
- **Bewegungs-Gesetz**: was der SPIELER bewegt, fliegt als Körper im Trage-Bogen ÜBER dem Tisch; was der TISCH liefert, reist als LICHT über die Adern (Punkte zum Balken, Geld, Energie); was er präsentiert oder einzieht, fährt per Hebebühne UNTER ihn. Neue Ausnahmen werden hier benannt oder es gibt sie nicht; benannt sind: das Band des LEXIKONS (der Spieler zieht es in seiner Grube, die Körper liegen darauf), Modul-Pakete (der Deckel fährt über der Grube ab), die Würfel nach der Hand (fliegen im Trage-Bogen auf ihren Sitz im Vorrat, `_fly_dice_home`) und die Beute (ihr Rohling rutscht unter dem Tisch aus der Wanne durch den Einlauf auf den Grubenboden und verwandelt sich dort; am Etappenende steigt sie aufs Glas, dann fliegt jedes Stück an seinen Platz, Chips und Energie werden Licht; in den Abfluß fällt nur beim Fumble etwas). Geparkt mit Wetten und Expansions: `_fly_bet_stake`, `_fly_rig_choice`, `_fly_patch_tile`.
- **Sichtbar heißt bedienbar**: Bedienung hängt an Sichtbarkeit, nie an der Kamera-Station. Benannte Ausnahmen:
  - Solange die Wahl des Balkens offen ist oder Punkte reisen (`Phase.ASSIGN`, `_assign_running`), antworten nur Hover, Kamera und die Balken; ein Klick überspringt das Licht. Beim Zählen davor läßt ein Klick den Rest auf einmal fallen, der zweite setzt die Zahl. Balken und Block-Wähler nehmen Klicks von Grube, Übersicht und Wertung; NEHMEN ist endgültig, denn erst die Zählung danach verrät die Punkte: vorher bieten die Balken nichts an, und über der Grube steht nur der Wert der Kombination. Rechtsklick nimmt nur die Rückfrage vor dem BEENDEN zurück.
  - THEKE, WERKSTATT (Prägebank, Lager) und LEXIKON nehmen Klicks nur an der eigenen Station; aus der Ferne wird der Klick zum Zoom, Hover antwortet überall (am Lexikon nur dort). Ein Klick auf einen Vorrats-Würfel oder ein Nummernschild legt seinen Block auf die Bank, von außen fährt er dazu an die Werkstatt.
  - Das RAD der Viertel im Hub nimmt Zug und Klick nur an der eigenen Station und zwischen den Händen (`_wheel_live`), sein Hover ebenso; offen schließt der Rechtsklick erst das Rad, dann führt er hinaus. Wer den Hub verläßt, findet es wieder zu und beim laufenden Viertel.
  - Die Tasten FERTIG (Theke, Werkstatt) FAHREN nur, sie sperren nichts: Laden und Werkstatt bleiben offen und frei zu betreten, bis BEGINNEN an der Grube die Etappe startet. Der Rechtsklick führt von beiden in die Übersicht, außer er trifft Ware (sperrt), einen vollen Platz der Prägebank (wirft aus) oder einen gelagerten Stempel (behalten, goldenes Schloß). Mit einem Stempel in der Hand bleibt man an der Werkstatt: der Rechtsklick dreht ihn überall, ein Klick daneben tut nichts.
  - Module umstecken nur an der KOMBINATIONEN-Station (`_part_moves_live`).
  - MODAL sind Titel, Paket-Öffnung, Modul-Einbau, das Nehmen der Beute (ohne Wahl) und die Wahl des weichenden Charms (`_charm_pick`): solange sie stehen, schweigt der Rest.
  - Kombinations-Zeilen: liegt ihre Kombination, wählt ein Klick ihre Würfel, auch von der Grube aus.
- **Das Rad zoomt nur aus der Übersicht** (in die Freikamera); an Stationen steht die Kamera fest, zurück führt der Rechtsklick. An der Werkstatt rückt es das Band des Lagers unter dem Zeiger und dreht sonst den geführten Stempel, an der Jukebox die Cover, am Lexikon rückt es das Band.
- **Tisch-Löcher** sind Plätze in `TableScreen` (`PIT_…`, `MAX_PITS` in Skript UND beiden Shadern gleich; stehende Möbel in `PERMANENT_PITS`).
- **Sichtprüfung** bei 1280 × 720; lesbar ist Schrift ab etwa 10 Bildschirm-px an ihrer Station.

### Farben
Jede Wertungsart hat EINE Farbe, überall: Basis cyan (`TableScreen.TRAIL_BASE_COLOR`), Mult gold (`TRAIL_MULT_COLOR`), Krit pink (`CRIT_COLOR`), Geld grün (`CasinoStyle.MONEY`), Energie violett (`CasinoStyle.ENERGY`). Auswahl ist gold, Änderung zum Besseren grün, Verlust und Ungültiges rot. Balken füllen cyan bis gold. SELTENHEIT hat EINE Skala an jeder Ware: Silber, Grün (ungewöhnlich), Blau (selten), Violett (episch), Gold (legendär). Jede Stempel-Sorte hat ihre eigene Farbe, an Riegel, Paket und Lager dieselbe (Zahlen grün, Material pink, Essenzen violett, Sonder orange).

## Das Spiel in Kürze
Die Regeln bucht `GameRun`; Zahlen stehen als Konstanten dort. Pläne mit Begründung und Offenem in Klammern.

- **Lauf** (`plan_vier_viertel.md`): Eröffnungsladen → vier VIERTEL zu drei Etappen (`QUARTERS`, `STAGES_PER_GOAL`). Die dritte ist die ZIEL-ETAPPE: bis zu ihrer letzten Hand braucht das Viertel 10 Level der Mitte (`LEVELS_PER_GOAL`), sonst ist der Lauf zu Ende (`lost_reason`). Danach beginnt der Zähler bei 0, das Viertel bleibt als Zahl stehen (`quarter_levels`), der PREIS des nächsten Levels läuft weiter; je Viertel verteuert ihn ein eigener Faktor (`QUARTER_FACTOR`). Dazu das LAUFZIEL (`RUN_GOAL` 50): es zählt erst mit Viertel 4, das darum verlangt, was noch fehlt (`goal_level()`). Früh sind Level billig, machen aber alles Spätere teurer. Mit Viertel 4 ist der Lauf GEWONNEN und zu Ende (`run_won`), Wertung ist die Summe der Level. Freie Etappen sind nicht zu verlieren. Laden, Schwarzmarkt und Werkstatt sind während der Etappe zu.
- **Zwischen den Läufen** (`Prestige`, Karte NEUER LAUF, `NewRunView`): bleibt nur der Bestwert je Stufe der STARTKOSTEN (`record_of`: ein gewonnener Lauf steht vor jedem verlorenen, dann zählen die Level; alle drei Balken × 3 je Stufe, `cost_step`; die nächste öffnet ein Sieg) und die Wahl des STARTSATZES (`StartSet`, alle vier frei). Stärker wird man allein im Lauf. Gespeichert in `user://prestige.cfg`; Proben und Tests nehmen IMMER einen eigenen Pfad. Der Lauf selbst wird nicht gespeichert.
- **Ausbau** (`plan_charm_ausbau_laden.md`, `CharmWay`): zwölf Charms lassen sich im Lauf ausbauen, jeder in EINER von zwei RICHTUNGEN, die einander ausschließen; die Wirkung der neuen Diskette steht STATT der alten. Ein Ausbau liegt im Regal auf dem Platz eines Charms, nur zu einem Charm im Dock, der noch keinen trägt, höchstens einer je Regal und dieselbe Richtung nicht zweimal je Besuch (`ShopStock.roll_way`). Er kostet nach der Seltenheit der Richtung, braucht keinen freien Projektor und ersetzt die Diskette am selben Platz (`install_way`); wird der Charm vorher verkauft, verfällt das Angebot. Ein Totem kopiert ihn mit. Marken ◆◇, der zweite Rahmen und der Lichtkegel zeigen ihn. VERSUCH: Charms mit Ausbau liegen dreimal so oft im Lostopf (`TRIAL_PULL`).
- **Etappe** (Blöcke: `plan_etappe_drei_balken.md`): drei BLÖCKE (`BLOCK_COUNT`; der Vorrat zeigt `BLOCK_SEATS` Reihen, die übrigen leer, bis die Zahl einstellbar ist) zu sechs Würfeln, jeder spielt höchstens zweimal (`USES_PER_BLOCK`), also 6 Hände (`hands_per_stage()`). Vor jeder Hand wählt der Spieler den Block (`BlockPickerBody` oder die Reihe im Vorrat), nach dem NEHMEN den EINEN Balken, der sie wertet und die Punkte bekommt. Jede gewonnene Etappe zahlt $10 (`STAGE_INCOME`). BEENDEN (auf der Taste NEHMEN, solange keine Hand liegt) geht in freien Etappen jederzeit, in der Ziel-Etappe ab dem Ziel; jede ungespielte Hand bringt 1 ⚡, die Grube fragt vorher nach. Würfel tauschen nur innerhalb ihres Blocks (`swap_pool`).
- **Balken**: die drei über der Grube behalten Kosten, Punkte und Stand den GANZEN Lauf (`Stage` reicht `bars` weiter). Sie beginnen bei `COST_START` mal dem Maßstab der Startkosten (`cost_scale`), jeder volle verteuert den nächsten: an den Seiten um einen Faktor, der selbst wächst (`COST_FACTOR`, `COST_STEP`), an der Mitte um den des Viertels. Nur die MITTE zahlt und nur sie läuft über, ohne Grenze: ihre vollen Durchgänge sind die LEVEL des Laufs, ihre Abschnitte (2 bis 5) zahlen je ein Stück BEUTE, der letzte zwei; jedes Stück würfelt nach der Chancentafel. Die ART (`KIND_WEIGHTS`: Chips, Energie, Stempel, Module, Essenzen) liegt vorher als ROHLING in der Wanne, Seltenheit und Inhalt werden beim Verdienen gewürfelt und zeigen sich in der Grube. Die Seiten zählen nur voll, je Hand einmal: rechts steigt für den ganzen Lauf der AUFSTIEG (`rise_chance`: Chance auf ungewöhnlich oder besser; keine Seltenheit wird je häufiger als die vorige, `Stage.odds_at`), links gibt die MENGE jedem noch offenen Abschnitt der SICHTBAREN Mitte +1 Stück (`bonus`); das hält bis zu deren Ende, auch über Etappen.
- **Takt der Wirkungen**: „erste Hand“ ist die erste der Etappe und in der Ziel-Etappe die erste an der Mitte (`first_hand(bar)`), „letzter Einsatz“ die letzte Hand seines Blocks (`last_use()`); was sich über Hände aufsummiert, zählt nur die desselben Blocks (`block_mark`). Was Charms einer Hand in andere Balken weiterleiten, gießt `GameRun._pour_hand`.
- **Beute** (`Pot`, `PotPrize`, `StageRewards`): in der Grube liegt nur, was die Mitte verdient hat (`pot.loot`, `PotLootBody`); was noch unter dem Balken liegt (`BarWareBody`), ist vor dem Fumble sicher. Sie gehört dem Spieler erst am Etappenende, dann geht alles ohne Wahl an seinen Platz (`take_pot`); was keinen findet, zahlt seinen Ladenpreis. Rechts der Grube steht die CHANCENTAFEL (`RarityOddsView`) mit den fünf Seltenheiten in Prozent.
- **Fumble**: ein Neuwurf ohne Verbesserung (weder ranghöhere Kombination noch mehr Punkte) kostet die Hand samt Einsatz und beim n-ten Fumble der Etappe n zufällige Stücke Beute (`stage_fumbles`, `next_fumble_cost`); liegt nichts, nur die Hand. Punkte in den Balken bleiben; der letzte Fumble einer freien Etappe oder nach erreichtem Level gewinnt sie. Fünf Lampen auf dem Rahmen der Grube zählen mit (`PitRailBody`).
- **GEPARKT** hinter Schaltern, nicht gelöscht: Prestige samt Punkten, Aufwertungen (`Upgrade`: `free_throws_left`, `loot_safe`, `encore_open` …), Wahlen nach dem Lauf (`RunChoices`) und den Wegen aus `ItemPath` (`Prestige.ENABLED`, `plan_aufwertungskarten_prestige.md`; der alte Stand bleibt in der Datei), das ANGEBOT um die Ziel-Etappe (`RunOffer.ENABLED`, `OfferView`, `_offer_hold`, `retired_blocks`; `plan_ziele_angebote_prestige.md`), die Balken-Regeln (`BarRule.ENABLED`), Nebenwetten (`SideBet.ENABLED`, `plan_wetten_aus_dem_topf.md`) und Expansions samt Patches, Firmware, Ansage und Entlader (`ExpansionRig.ENABLED`). Ihre Wege fragen den Schalter; Einzelheiten in `scripts/core/CLAUDE.md`.
- **Stempel** (`plan_stempel_riegel.md`, `plan_block_brett.md`): ein `Pack` trägt `stamp` (`BossStamp`: zusammenhängende Form × EINE Wirkung, alle Zellen gleich), `charges` (1–3; leer brennt er aus) und EINE Seltenheit (`rarity`; sie wählt Form, Wert, Material-Stufe und Preis, Rezepte in `scripts/data/CLAUDE.md`). Sorten: Zahlen (Normal, Breit, Hoch), Material, Sonder (feste Seltenheit; dort auch die Faktoren ×2/×4). Sein Körper ist der RIEGEL `StampStick`, die Seltenheit seine Lampe.
- **Prägebank** (`PressBenchView`/`PressBenchBody`, `plan_block_brett.md`): EIN Block liegt auf, der SPIELER wählt ihn (`choose_bench_block`, Klick auf Würfel oder Nummernschild im Vorrat; frei, solange der Laden offen ist); ein Wechsel schickt das Gesteckte heim. Seine sechs Würfel liegen aufgeklappt als Spalten eines 6 × 6-Bretts. Darunter das KREUZ (`plan_werkstatt_kreuz.md`, `StampBlockBody`): vier PLÄTZE (`PRESS_READERS`), Zahlen, Material, Essenzen nehmen nur ihre Sorte, der JOKER jede und allein den Sonderbestand (`slots_fit`). Ein Tipp im Lager steckt in den eigenen Platz (voll heißt Tausch); ein Klick auf den Joker macht ihn SCHARF, dann geht der nächste Stempel jeder Art dort hinein. Ein Klick aufs Brett heftet, Rechtsklick oder Rad dreht. Je Stempel 1 Ladung, eine Essenz gehört EINEM Würfel. Gebucht wird alles oder nichts, in Planfolge (`press_cards`); das Brett zeigt immer das Ergebnis. Jeder Block nimmt EINE Prägung je Besuch, im Eröffnungsladen wie nach jedem Kampf (`pressed_blocks`, `block_pressable`); ein geprägter steht im Vorrat dunkel.
- **Lager** (`StampStoreView`/`StampStoreBody`): je Platz eines, in den Tisch versenkt und durch eine Kerbe mit ihm verbunden; alle vier sind zugleich offen (beim Joker liegt der Sonderbestand). Zwei Reihen auf einem BAND, das Beste links; der Spieler ZIEHT es wie das Lexikon. Zahlen und Material tragen Tasten der AUSWAHL (`set_filter`): ALLE, je Endziffer bzw. je Material, immer genau eine; sie zeigt nur, verschmolzen wird das ganze Lager. Keine Grenze. Der gewählte Stempel liegt ganz und lesbar in seinem Platz. Ist sein Platz voll, wird ein Lager dunkler, bleibt aber bedienbar. Ein Rechtsklick BEHÄLT einen Stempel (`Pack.kept`): kein Verschmelzen nimmt ihn.
- **Auto-Verschmelzen** (`merge_all`, Vorschau `merge_plan`): je drei Stücke einer Sorte und Seltenheit werden ein zufälliges der nächsten mit einer Ladung, in Kette bis zum HALT der Sorte (ungewöhnlich, selten, episch oder aus; `merge_stop`, Klick auf die Zahl am Block). Eine Taste je Sorte, eine für alle; kostenlos, nie Sonderbestand, nie Behaltenes oder Gestecktes; die schwächsten gehen zuerst.
- **Materialien** (`plan_material_stufen.md`): sieben (Rubin, Bernstein, Gold, Knochen, Glas, Kupfer, Quarz) sagen, was eine Seite beim Werten zahlt, je in Stufe I–III (`DieMaterial.MAX_LEVEL`). Eine Seite trägt EIN Material; dasselbe hebt die Stufe, Fremdes überschreibt (`CardStamping.apply_material`). Die Stufe zeigt die Form der obersten Terrasse (Quadrat, Achteck, Kreis); nur Stufe III bewegt sich und glüht.
- **Essenzen**: ein Stempel ändert Seiten, eine Essenz FÜLLT den ganzen Würfel und ersetzt dessen alte. Ihr Körper ist der Riegel mit drei Glasrohren, auf der Bank eine Ampulle über der Spalte (`EssenceVial`).
- **Pakete** (`plan_paket_magazin.md`): fünf Sorten (Zahlen, Material, Sonder, Essenzen, Module) in fünf SELTENHEITEN (Sonder ab selten, Module bis episch); außen stehen nur diese beiden. Jedes zeigt 3 Optionen und erlaubt 1 Wahl (`PackChoice`). Zahlen und Material: alle drei in der Seltenheit des Pakets (mit `CardPack.STEP_UP_CHANCE` eine höher), je ein Normal, Breit, Hoch bzw. drei verschiedene Materialien; die übrigen Sorten: eine sicher in dieser Seltenheit, die anderen höchstens. Sie öffnen SOFORT beim Kauf: Stempel und Essenzen als Seite im Hub (`PackChoiceView`), Module über der Grube.
- **Theke** (`plan_laden_theke.md`, `ShopController`, `SecretShopView`/`SecretShopBody`): offen vor Etappe 1 und nach jeder gewonnenen. Oben das Regal für Geld (vier Charms, vier Paket-Bahnen `SHOP_PACK_LANES`, Nachschub, die ersten `free_restocks()` je Besuch gratis), darunter der Schwarzmarkt für Energie in zwei Schubfächern (`SECRET_BAYS`) und dem TRESOR, den das erste geschaffte Viertel mit einem Projektor öffnet. Wie selten die Ware ist, sagt die Chancentafel (`shop_odds`; im Schwarzmarkt ab selten), jeder Preis schwankt um ein Fünftel. Ein Rechtsklick SPERRT eine Ware des Regals (bis zum Kauf), die Taste sperrt alle. Ein Mittelklick IGNORIERT einen Charm oder Ausbau: er liegt im ganzen Lauf nicht mehr aus (`GameRun.ignored`). Am vollen Dock ist ein Charm-Kauf ein TAUSCH: der Spieler wählt, welcher weicht, dessen Verkaufswert geht vom Preis ab (`swap_charm`); im Schwarzmarkt kostet der neue die volle Energie, der alte bringt sein Geld.
- **Charms** sind Disketten (`CharmDiskView`) in Projektoren (`CharmReaderView`): `START_PROJECTORS` bis `MAX_PROJECTORS`, weitere nur im Schwarzmarkt.
- **Kombinations-Reihen und Module** (`plan_kombi_reihen.md`, `plan_modul_reihen_staerke.md`, `ComboRows`, `ComboRowView`): die zwölf Kombinationen liegen nach Seltenheit in vier Reihen zu dritt; die drei einer Reihe teilen sich ihre fünf Steckplätze (`SLOTS_PER_ROW`), Grundwert und Wachstum bleiben je Kombination. Zwei gleiche MODULE (`ComboPart`) gleicher Stufe VERSCHMELZEN beim Einbau oder Umstecken zur nächsten (bis V). Der Wert eines Moduls ist EINE Zahl: Stufe plus fester Zuschlag je Reihe über der untersten (`value_at(level, tier)`, `ROW_BONUS`; die Kopplung hat keinen). Jede Auskunft darüber ist dieselbe Karte (`ModuleCardView`); Laden und Beute geben Stufe I, der letzte Abschnitt der Mitte Stufe II (`found_level`), Schwarzmarkt-Module haben keine.
- **Lexikon** (`plan_lexikon_grube.md`, `LexikonPitView`): links am Tisch versenkt läuft ein Band mit allem, was es gibt, als Körper, der Text auf seinem Boden; geordnet nach Kapiteln, Charms als Raster mit Fach, alles andere als Zeile. Der Spieler zieht es; die Leiste links, Verweis-Wörter (auch an Theke und Grube) und `open_lexikon(id)` lassen es springen, ZURÜCK und VOR gehen die Sprünge ab, der Rechtsklick verläßt es. Alles ist von Anfang an sichtbar, Besessenes trägt ein grünes Licht.
- **Geld und Energie**: das Chip-Tray (`ChipTrayView`) ist eine reine Funktion des Geldes. Die Akku-Bank ist `EnergyBankView`; ihr Deckel beginnt bei 20 (`START_ENERGY_ROWS`).

## Wörter: UI ≠ Code

| UI | Code |
|---|---|
| Stempel (Körper: Riegel) | `Pack`, `pack.stamp`, `StampStick` |
| Lager; Platz (der Bank), Joker, scharf; Halt, Behalten | `StampStoreView`; Leser `PRESS_READERS`, `JOKER`, `armed`; `merge_stop`, `kept` |
| Gehäuse, Platz-Block, Kerbe; Band und Auswahl (eines Lagers) | `PressBenchBody`, `StampBlockBody`, `inlets`; `offset`, `filter` |
| Energie (⚡), nie „Ladung“ | `energy` |
| Ladung (eines Stempels) | `Pack.charges` |
| Etappe | `Stage` (`run.stage`), `stage_number`, `stage_state()` |
| Balken: Menge, Mitte, Seltenheit | `stage.bars[i]`: `Stage.AMOUNT`, `CENTER`, `RARITY` |
| Level (im Viertel); Level des Laufs; Abschnitt; Kosten; Verlauf einer Buchung | `level()`; `run_level()`, `runs`; `sections`; `goal`, `cost`; `receipt["steps"]` |
| Ziel-Etappe; Viertel; Viertelziel; Laufziel | `goal_stage`, `is_goal_stage`; `quarter`, `current_quarter()`, `quarter_levels`; `target`, `goal_level()`; `run_goal()` |
| Angebot (geparkt): Vorsprung, Im Plan, Rückstand; Hebung, Nachlaß (nur im Code) | `run.offer`: `RunOffer.AHEAD`, `ON_TRACK`, `BEHIND`; `run_goal_shift`, `goal_relief` |
| Ausbau; Richtung; Diskette mit Ausbau; ihre Wirkungs-id | `CharmWay`; `way`; `Charm.with_way`; `effect_id()` |
| Rad (der Viertel); Krone; Etappen des Laufs | `QuarterWheelView`; `_rays`; `stage_history`, `StageText.stages_of` |
| Wagen (je Viertel einer); Schacht, Block (je Level einer), Graben (dazwischen), Deckel | `LevelWagonsBody`, `dock`; `LevelShaftBody`, `LevelStack`; `PIT_LEVELS` |
| Startkosten; Startsatz; Aufgeben | `cost_step`; `StartSet`; `book_run(run, true)` |
| Rohling; Wanne (unter der Mitte) | `LootBlank`; `BarWareBody`, `PIT_BAR` |
| Aufstieg; Stück aus der Menge; Art (eines Abschnitts) | `rise_chance`, `odds`; `bonus`, `extra`; `kinds`, `roll_kinds` |
| Block; Einsatz; Hand | `BLOCK_SIZE`; `block_uses`, `USES_PER_BLOCK`; `hands_left()` |
| Beenden (und seine ⚡) | `finish_stage()`, `finish_energy` |
| Beute (in der Grube) | `run.pot` (`Pot`), `pot.loot`; `take_pot()`, `pot_payout_pending`; `PotPrize`; Körper `PotFloorBody`, `PotLootBody` |
| Chancentafel | `RarityOddsView`, `odds_window` |
| Tresor (Fach im Schwarzmarkt) | `_open_vault`, `SecretShopView.VAULT_NAME` |
| Powerbank | `PotPrize.ITEM_POWERBANK` |
| Lexikon: Band, Leiste, Fach (eines Charms); seine Station | `LexikonBand`, `LexikonRailView`, `KIND_DRAWER`; `CameraRig.Mode.BANK` |
| Licht-Ader | `LedStripView` |
| Modul; Stufe; Verschmelzen | `ComboPart`; `level`; `merges_with`, `merged`, `merge_result` |
| Reihe (der Kombinationen; „Reihe 4“ ist die seltenste) | `ComboRows`, Index 0 = „Reihe 4“ |
| Essenz (Körper: Drilling, Ampulle) | `Essence`, `soul_…`; `StampStick.is_vial`, `EssenceVial` |
| Gravur; Stufe (I–III) eines Materials | `Engraving`; `levels`, `raise` |
| Diskette, Projektor | `CharmDiskView`, `CharmReaderView` |

Tot im UI: Prestige, Aufwertung, Wahl nach dem Lauf, Meisterschritt, Zusage, Freiwurf, Versicherung, Zugabe, Angebot, Vorsprung, Im Plan, Rückstand (alle geparkt), Boss, Boss-Regel, Akt, Endlos, Bosskampf, Boss-Fach, Boss rufen, Ziel n×, Durchgang, neue Regel, Doppel-Chance, Gem, Topf, Gewinn (als Topf-Wort), Gewinntafel, Sofortgewinn, Zählleiste, Kondition, Runde, Blind, Boss-Runde, Überladung, Aufschieben, Vorschuß, Hebel, Seele, Standard, Edel und Royal (Pakete tragen Seltenheiten), Leiterbahn (als Karte), Schaltung, Schaltfeld, Löten, Deal, Faktor, Vertrag, Stresstest, Quota, Punkteziel, Ante, Prägenetz, Serie, Magazin, Reihe und Auszahlen (für die Beute), Verschmelzer, Lager voll, Bündel, Haufen, Kasse, Ware und Hauptgewinn (für die Beute), Kristalle, Stehen lassen, Data-Card, Datenkarte, Dotierung, Veredelung, veredelt, Rune, Schild und Ernte (als Runen), Vakuum, Bauteil (für Module), Groß und Kolossal (für Stempel; ihre Güte-Achse ist die Seltenheit). Das „Unter der Theke“-Regal heißt im Code `secret_…`.
