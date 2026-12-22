# Plan: Material-Stufen, Quarz, Runen entfallen

Stand 2026-12-21: beschlossen und gebaut (Wellen A1, A2, B, C). Offen bleiben Abschnitt 5 und ein Befund der Sichtprobe: im 2D-Netz liest Stufe 2 bei kleinen Zellen als Doppelrand. Ersetzt die Veredelung (zwei Zustände, eigener Stempel) durch drei Stufen je Material und löst die Runen auf: Echo wird das Material Quarz, Schild und Ernte entfallen. `[U]` = geschätzt, ungemessen (der Simulator läuft nur auf Ansage). `[F]` = meine Festlegung, vom Spieler noch nicht bestätigt.

## 1. Warum
- Veredeln braucht heute einen eigenen, einzelligen Sonderstempel. Mit Stufen wird jeder Material-Stempel zur Lage-Frage: möglichst viel Gleiches treffen, nichts Fremdes überschreiben.
- Drei Runen tragen eine ganze Sorte (Paket, Shader, Geometrie, Vakuum). Nur Echo soll bleiben.
- Die Stufe 3 fast jedes Materials liest die ZAHL der Seite: Augen werden zur gemeinsamen Achse.

## 2. Regeln (vom Spieler entschieden)

### 2.1 Stufen
- Eine Seite trägt EIN Material in Stufe 1, 2 oder 3. Mehrere Materialien auf einer Seite gibt es nicht.
- Dasselbe Material noch einmal hebt die Stufe: ein Stempel der Stufe 1 macht aus 1 eine 2, ein Stempel der Stufe 2 aus 2 eine 3. Stufe 3 ist das Ende.
- Der Veredelungs-Stempel entfällt.

### 2.2 Wirkungen
Je Auslösung der Seite; „Augen“ ist der Wert, mit dem die Zündung beginnt.

| Material | Stufe 1 | Stufe 2 | Stufe 3 |
|---|---|---|---|
| Rubin | +4 Mult | +10 Mult | Mult + Augen |
| Bernstein | +20 Basis + Augen | 10 × Augen Basis | Augen² Basis |
| Gold | +$ Einerstelle | +$ Einer- plus Zehnerstelle (59 → $14) | +$ Quersumme (9999 → $36) |
| Knochen | Seite wächst +3 | wächst 10 % | wächst 20 % |
| Glas | Krit ×2 | Krit ×3 | Krit × höchste Ziffer (193 → ×9) |
| Kupfer | +1 ⚡ | +2 ⚡ | +3 ⚡ |
| Quarz (neu) | +1 Auslösung | +2 Auslösungen | +3 Auslösungen |

- Glas schrumpft in JEDER Stufe 20 % (aufgerundet, mindestens 1) je Auslösung, nach dem Krit.
- KEINE Mindest- oder Höchstwerte: jede Stufe ist ihre reine Formel. Auf kleinen Seiten kann eine höhere Stufe darum weniger zahlen als die darunter (Rubin 3 und Bernstein 3 unter 10 Augen, Knochen 2 unter 30, Glas 3 mit höchster Ziffer 1 oder 2); das ist gewollt, die hohen Stufen gehören auf große Zahlen. Prozente runden auf, ein Krit von ×1 ist keiner.
- Alle Zahlen `[U]`. Gold Stufe 1 zahlt bis $9 statt heute $3: die Geld-Balance ist ungemessen.

### 2.3 Runen
- Schild und Ernte entfallen ersatzlos. Echo wird das Material **Quarz**; die Sorte „Rune“ stirbt in UI und Code.
- Quarz ist ein Material wie jedes andere: eine Quarz-Seite trägt nichts sonst. Seine Auslösungen sind die Seiten-Achse (additiv neben den Retrigger-Charms).

## 3. Meine Festlegungen `[F]`

### 3.1 Die Stempel-Regel genau
Eine Material-Zelle trägt `level` 1 oder 2. Trifft sie eine Seite:
- ohne dieses Material (nackt oder fremd): die Seite bekommt das Material in der Stufe der Zelle; Fremdes wird überschrieben, seine Stufe ist verloren;
- mit demselben Material in Stufe f: ist Zell-Stufe ≥ f und f < 3, steigt die Seite auf f + 1; sonst verpufft die Zelle (`FIZZLE_LEVEL`, ersetzt `FIZZLE_DOPED`).

Stufe-3-Stempel gibt es nicht; Stufe 3 entsteht nur durch Heben. Stufe 2 fällt nach Güte des Pakets (Standard 10 %, Edel 25 %, Royal 45 % `[U]`), lose Quellen kappen auf Stufe 1 außer dort, wo sie Stufe 2 ausdrücklich versprechen. Alle Zellen eines Stempels tragen dieselbe Stufe. Pointer, Spiegel, Raster und Prisma tragen Material SAMT Stufe weiter wie heute.

### 3.2 Wörter
- UI: „Stufe 1/2/3“, am Namen als „Rubin II“, „Rubin III“. Tot im UI: Veredelung, veredelt, Rune, Echo (als Rune), Schild, Ernte.
- Code: `DieMaterial.QUARTZ`, `MAX_LEVEL := 3`, `DieDefinition.raise(face)` statt `dope`; `Rune`, `RuneEffects`, `KIND_RUNE`, `KIND_DOPE`, `Engraving.DOPING`, `RUNE_PREFIX` sterben.

### 3.3 Was an den alten Regeln hing

| Ding | neu |
|---|---|
| Härteofen | „Seiten der Stufe 3 wirken doppelt.“ (Auszahlung, nie der Schwund) |
| Vitrine | +2 / +4 / +6 Mult je oberer Material-Seite nach Stufe `[U]` |
| Gütesiegel | „…immer eine Material-Seite der Stufe 2.“ |
| Firnis | „Material-Seiten zählen eine Stufe höher“ (höchstens 3, jedes Material, beim Zählen und Nehmen; die Stufe der Seite bleibt) |
| Lasurpinsel | Firnis trifft Stufe 3: stattdessen ein Stempel desselben Materials, Stufe 2 |
| Blutdiamant, Bernsteinzimmer, Goldschmied, Goldader, Knochenleim, Knochenmark, Glasbläserpfeife | unverändert, Aufschlag auf jede Stufe |
| Midashandschuh | Gold Stufe 1; eine Gold-Seite bleibt, wie sie ist |
| Schutzfolie | „Würfel ohne Material und Essenz: +15 Basispunkte.“ |
| Stichel, Leuchtfarbe | sterben |
| Vakuum, Glasglocke | sterben (ohne Runen keine Wirkung; der Eintrag in `ESSENCE_REQUIREMENT` geht mit) |
| Stickstoff | bleibt; `loss_shield` kennt nur noch ihn |
| Zyanidgas, Scheidewasser | unverändert (zählen Gold-Seiten) |
| Gold veredelt: Zuschlag je Gold-Seite | stirbt (`gold_neighbors`) |
| Nebenwette mit Veredelungs-Stempel als Gewinn | zahlt einen Material-Stempel der Stufe 2 |
| Sonderbestand (Schwarzmarkt, Sonderposten) | ohne Veredelung; `Engraving.SPECIAL_WEIGHTS` neu gewichten |
| Runen-Paket, Runen-Stempel, Regal-Sorte Runen | sterben; Auslage Zahlen 18 / Material 12 / Sonder 4 `[U]` |
| Shader-Patch Relief | „Je Stufe über 1 zählt ein Material {v} % mehr.“ |
| Expansion Runtime | „Quarz wirkt auch für den nächsten Würfel der Zählreihe.“ Auslage, wenn der Spieler Quarz besitzt |
| Logbuch | „+{v} Mult je wirkendem Quarz, steigend.“ |
| Threading | „Weitergegebenes Quarz: {v} % Chance auf eine weitere Auslösung.“ |
| Heap | „Jede weitergegebene Auslösung: +{v} Basis.“ (Zahlen der Firewall) `[U]` |
| Firewall | stirbt |
| Broadcast | „Das stärkste Quarz der Hand wirkt für alle Würfel.“ |
| Installer | „Trägt die Seite rechts kein Material, wird Quarz Stufe 1 dauerhaft kopiert. Einmal je Hand.“ |

### 3.4 Aussehen: Terrassen (vom Spieler an der Sichtprobe entschieden, 2026-12-21)
Vorlage ist die Attrappe `tools/godot_material_levels_probe.gd` (Bild `E:/Generated Images/Fumble/material_stufen_2026-12-21/terrassen.gif`); die Maße unten weichen von ihr ab und gelten.
- **Die Stufe ist eine ZAHL von Terrassen**: und jede hat ihre FORM (entschieden 2026-12-22): Stufe 1 ist die flache quadratische Seite, Stufe 2 trägt ein Achteck darauf, Stufe 3 einen Kreis auf dem Achteck. In Spielgröße sind Ringe nur 1 bis 2 Pixel breit; die freien Ecken zeigen die Form.
- **Maße**: das Achteck reicht fast bis an den Rand (0,96 der Einlage), der Kreis mißt 0,75 (Platz für drei Stellen). Unter dem Kreis liegt das Achteck dunkel (`under` je Material, Gold bronzen, Knochen warmbraun). Jede Terrasse hat außen einen Schlagschatten und innen einen hellen Grat, damit sie als Stufe liest.
- **Jede Terrasse trägt die Oberfläche IHRER Stufe**, die Ringe darunter bleiben sichtbar: außen roh, dann veredelt, innen das Beste. NUR die Stufe 3 bewegt sich: die Oberfläche ihres Kreises, sein glühender Saum mit zwei kreisenden Funken und der atmende Schein auf dem dunklen Achteck (`aura`, entschieden 2026-12-22); Stufe 1 und 2 stehen still, auch als Ring einer Stufe-3-Seite.
- **Dunkle Fuge** zwischen Würfelrahmen und Einlage, damit helle Materialien als Einlage lesen. Eine blanke Seite bleibt schwarzes Glas.
- Fassungen an den Ecken (`die_dope_mount`), Glut-Leiter und Sättigungs-Stufe (`LEVEL_SATURATION`) entfallen: die Stufe liest allein über Terrassen und Oberfläche.

| Material | Stufe 1 (roh) | Stufe 2 (veredelt) | Stufe 3 (bewegt) |
|---|---|---|---|
| Rubin | rauher dunkler Stein | geschliffene Facetten | feinere Facetten, ein Glanz kreist |
| Bernstein | trübes Harz | klar, Licht aus der Mitte | helle Schlieren treiben |
| Gold | gebürstet, stumpf | poliert, stehender Glanz | Spiegel, ein Glanz zieht durch |
| Knochen | matt mit Poren und Haarrissen | poliertes Elfenbein | Perlmutt-Schimmer wandert |
| Glas | mattiert | klar mit Reflex | Prisma, ein Regenbogen zieht |
| Kupfer | fleckige Patina | poliert | Lichtpulse laufen schräg |
| Quarz | milchig | geschliffene Facetten | Ringe laufen nach außen (Echo) |

- Farben: Knochen Stufe 1 heller und wärmer als in der Attrappe (Bein, nicht Leder), Quarz eisblau: heller und blasser als Glas, nie neutral (läge auf dem grauen Rahmen) und nie violett (Energie) `[F]`. Kein Glanz der Stufe 3 von Gold und Kupfer wird weiß, sonst verschluckt er die Ziffer. Der Abstands-Test der Materialien gilt für alle sieben in Stufe 1.
- Dasselbe Zeichen überall: 3D-Seite, 2D-Netz, Karten und Riegel zeigen die Terrassen (in 2D als dieselben Formen, `DieMaterial.terrace_outline`); ein Stufe-2-Stempel zeigt seine Zelle mit einer Terrasse.
- Die Regel „genau sechs Materialien, eine je Seite“ in `DieMaterial.all()` fällt: es sind sieben. Wer sich darauf stützt (Material-Stempel, Würfel-Ziehungen, Tests), wird geprüft. Quarz fällt als Stempel so selten wie bisher die Echo-Rune (`Rarity.RARE`) `[F]`.
- Hover und Karten nennen die Wirkung der STUFE (`short_for(level)`), der Name trägt die Stufe.

## 4. Bau in Wellen
Jede Welle endet in einem Zustand, der bootet. Getestet wird während der Arbeit nur per `-gselect`, die volle Suite EINMAL am Ende jeder Welle; danach Log auf `Ignoring|Parse Error` greppen und einmal headless booten (`scene_root.gd`). Kein Simulator. Die Wellen laufen NACHEINANDER (nie zwei Godot-Prozesse).

### Welle A1: Stufen, neue Wirkungen, Quarz in Daten und Regeln (Runen leben noch)
- `data/`: `DieMaterial` (`MAX_LEVEL 3`, `QUARTZ`, Texte je Stufe als Liste statt `short_doped`/`description_doped`), `DieDefinition` (`raise`, `set_face_material(face, id, level)`), `StampNet` (Material-Zelle mit `level`, `KIND_DOPE` weg), `BossStamp`/`Pack`/`CardPack` (Stufe würfeln, `dope_card` weg), `Engraving.DOPING` weg.
- `core/`: `MaterialEffects` nach Tabelle 2.2 (Ziffern-Helfer Einerstelle, Zehnerstelle, Quersumme, höchste Ziffer; Bernstein² in float; Glas kritet in jeder Stufe, Rubin nie), Quarz als Zuschlag der Seiten-Achse aus Material und Stufe, `payoff_repeats` ab Stufe 3, Firnis +1 Stufe. `CardStamping` nach 3.1. Die gespiegelten Läufe gemeinsam ändern: `DiceScoring._base_and_mult`, `ScoreBreakdown.build`, `apply_take_effects`, `plan_activation_money`, dazu `RoundEngine`.
- Charms, Seelen, Wette, Sonderbestand aus Tabelle 3.3, soweit sie an Stufen hängen.
- `dice/`, `ui/`, `scene_root`: nur so viel, daß alles parst und die Texte stimmen (Stufe im Namen, Wirkung der Stufe); bis A2 sieht Stufe 2 und 3 aus wie heute veredelt.
- Tests: `test_material_effects`, `test_die_material`, `test_copper`, `test_card_stamping`, die Wellen-Tests der Charms und was sonst an den geänderten Regeln hängt.

### Welle A2: Terrassen und Oberflächen (Abschnitt 3.4)
- Ein Seiten-Shader für alle Materialien (deckend), der Terrassen, Fuge und die drei Oberflächen je Material zeichnet; `die_dope_mount*` und `LEVEL_SATURATION` sterben. `DieFaceDisplay._dress_face` hängt ihn je Seite.
- Dasselbe Zeichen im 2D-Netz (`DieNetView`), auf Karten (`FaceCardView`), Stempel-Zellen und Riegeln; gebackene Seiten der Auskunft neu backen.
- Tests: `test_die_face_display`, `test_die_net_view`, `test_face_card_view`, `test_material_saturation` (stirbt oder wird zum Abstands-Test der sieben).

### Welle B: Runen raus
- Logik: `Rune`, `RuneEffects`, `runes`/`second_runes`/`third_runes`, `rune_slots`, `set_rune`, `runes_on`, `extra_rune_slots`, `book_take_runes`, die Runen-Schlüssel des ctx samt Schnappschüssen in `scene_root` (`pre_reroll_runes`) und `RoundEngine`.
- `ExpansionRig`: Runtime und seine Patches nach 3.3 (`pass_runes` reicht Auslösungen statt Runen-ids weiter), Relief, Auslage-Bedingung.
- Sorte: `SORT_RUNE`, `TYPE_DICE_MOD`, Regal, Farben des Lagers, Paket- und Riegel-Körper, Auslage-Gewichte.
- Charms Stichel, Leuchtfarbe, Glasglocke, Schutzfolie; Seele Vakuum.
- Anzeige: `RuneTextures`, `die_rune.gdshader`, Runen in `DieFaceDisplay`, `DieNetView`, `FaceCardView`, `DieInfoBand`, Lexikon.
- Tests: `test_rune_effects`, `test_rune_geometry`, `test_rune_visuals` sterben; Expansion-, Paket- und Karten-Tests ziehen nach.

### Welle C: Aufräumen
- Tote Assets (Runen-Texturen, Modelle gestorbener Charms), `tools/godot_rune_probe.gd` und Runen-Reste in den übrigen Proben, `tools/sim/sim_bot.gd` (nur anpassen, nicht laufen lassen).
- CLAUDE.md in Wurzel, `data/`, `core/`, `dice/`, `ui/`, `table/`: Absätze zu Materialien, Runen, Stempel-Sorten und die Wort-Tabelle UMSCHREIBEN.
- Sichtprobe der drei Stufen aller sieben Materialien bei 1280 × 720, Bilder nach `E:/Generated Images/Fumble/material_stufen/`.

## 5. Offen
1. UI-Wort „Stufe“ mit römischer Ziffer am Namen.
2. Kein Stufe-3-Stempel.
3. Stichel, Leuchtfarbe, Vakuum, Glasglocke und Firewall sterben, statt umgedeutet zu werden.
4. Geld aus Gold und alle Zahlen der Tabelle sind ungemessen.
