# Plan: Die RUNEN neu — vier Futhark-Zeichen, der RUNENSTEIN (2026-12-03)

Spieler-Entscheide aus dem Gespräch vom 2026-12-03. Ziel: Runen sind keine kleineren
Materialien mehr. **Materialien sagen, WAS eine Seite beim Werten zahlt; Runen sagen, WIE
der Würfel sich über die Zeit verhält** — öfter (Echo), länger (Schild), für den Lauf
(Ernte), für den Fortschritt (Los). Geld und Energie kommen nur noch aus Materialien.

## Spieler-Entscheide (verbindlich)

- Es bleiben genau VIER Runen. Funkenflug, Streulicht und Kehrseite sterben ersatzlos.
- Namen DEUTSCH und kurz, das ZEICHEN ist die echte Futhark-Rune.
- Der Datenträger der Runen-Karte wird ein RUNENSTEIN (Steinplatte), kein Sandstein und
  keine Tontafel mehr; die Keilschrift stirbt.
- Ernte löst nur beim WERTEN aus, wie die anderen Runen.

## Die vier Runen

| UI-Name | Code-Id | Zeichen | Futhark | Auslöser | Wirkung | Seltenheit |
|---|---|---|---|---|---|---|
| **Echo** | `Rune.ECHO` = `"echo"` | ᛖ | Ehwaz (das Gespann) | Seite wird gewertet | der Würfel löst einmal zusätzlich aus (heute Nachglühen, unverändert) | Selten |
| **Schild** | `Rune.SHIELD` = `"shield"` | ᛉ | Algiz (Schutz) | Seite verliert Augen | Verlust −3, stapelt mit Stickstoff und weiteren Schilden (heute Einbrand, unverändert) | Ungewöhnlich |
| **Ernte** | `Rune.HARVEST` = `"harvest"` | ᛃ | Jera (Jahr, Ernte) | Seite wird gewertet | die GENOMMENE Kombination wächst dauerhaft um 20 % der Augen dieser Seite (aufgerundet, mind. 1) Basispunkte | Selten |
| **Los** | `Rune.LOT` = `"lot"` | ᛈ | Perthro (Losbecher) | Seite wird gewertet | +1 Glück dauerhaft, höchstens einmal je Runde je Seite | Ungewöhnlich |

Kurztexte (`short`): Echo „+1 Auslösung“, Schild „Augen-Verlust −3“, Ernte „Kombination +20 %
der Augen“, Los „+1 Glück je Runde“. Klasse (`kind`): Echo „Wertung“, Schild „Schutz“,
Ernte „Wachstum“, Los „Glück“.

**Namens-Nachbarn:** die Charms Echo-Kammer und Echo-Totem tragen schon „Echo“; die
Echo-Kammer tut dasselbe für den ersten Würfel — das stützt den Namen, kein Umbau nötig.

### Ernte — Regeln
- Gerechnet in `RuneEffects.harvest_points(rune_ids, eyes, charm_ids)` =
  `maxi(1, ceili(eyes × 20 / 100))` × Stichel-Faktor (Stichel = 40 %, also ×2).
- Augen = die GEZEIGTEN Augen der Seite beim Werten (was der Spieler liest), vor
  Knochen/Glas-Wandel dieser Nahme.
- EINMAL je Nahme je Seite (wie Funkenflug heute), nie je Auslösung — Echo verdoppelt
  sie NICHT. Glieder (fremde Seiten) zünden keine Runen, also auch keine Ernte.
- Ziel: die Kombination der Nahme (`combo_key`), nicht die von Brücken mitgezündeten.
- Gebucht in `GameRun.combo_growth[key]` (`Vector2i(points, 0)`, derselbe Weg wie das
  Rampenlicht; neu `GameRun.harvest_combo(key, points)`), VOR dem Licht.
- Zeremonie: Licht vom Würfel zum Chip der Kombination (Tisch liefert → Licht), der Chip
  zeigt den neuen Wert mit dem Einschlag (wie Zählwerk: alten Wert halten bis zum Schlag).

### Los — Regeln
- `RuneEffects.luck_for_take(rune_ids, charm_ids)` = 1 × Stichel-Faktor.
- Höchstens EINMAL je Runde je Würfel-Seite: `GameRun.lot_claimed` (Set aus
  `die_key:face`, geleert in `apply_round_start_charms`); gebucht über `add_luck`
  (dauerhaftes `luck`, nicht `temp_luck`) VOR dem Licht.
- Zeremonie: Licht vom Würfel zur Glücks-Station; der Glückswürfel spielt seinen
  Auge-Schlag ohnehin über `luck_die_changed`.
- Gemessen werden soll in der Balance-Simulation (`tools/sim`): Glück-Tempo mit 0/1/3
  Los-Seiten. Bleibt es zu schnell, ist der Hebel „1 Glück je 3 Auslösungen“.

### Stichel
„Runen wirken doppelt“ gilt jetzt OHNE Ausnahme: Echo +2, Schild −6, Ernte 40 %, Los +2.
`MaterialEffects.loss_shield` zählt Schilde dafür mit dem Stichel-Faktor (Signatur braucht
die charm_ids).

## Was stirbt

- `Rune.SPARK_FLIGHT`, `Rune.STRAY_LIGHT`, `Rune.REVERSE` samt Glyphen, Profilen,
  Seltenheiten, Lexikon-Einträgen, `FaceCardView.RUNE_EFFECTS`-Zeilen.
- `RuneEffects.energy_for_take`, `stray_money`, `SPARK_FLIGHT_ENERGY`, `STRAY_LIGHT_MONEY`;
  `TakeReport.energy`/`sparks`/`stray` (nur, soweit allein von diesen Runen gespeist).
- Kehrseite als deterministisches Glied: `EssenceEffects.link_faces` (Runen-Teil) und
  `det_link_fire_count` samt Aufrufern in `material_effects.gd`, `round_engine.gd`,
  `scene_root.gd` (`_link_map`), `dice_scoring.gd`/`score_breakdown.gd` (`CTX_DET_LINKS`
  — prüfen, ob noch eine andere Quelle det-Links liefert; sonst stirbt der Kanal ganz).
  Röntgenlicht (`essence_link_faces`) bleibt unberührt.
- `scene_root._play_rune_energy_volley`, soweit nur Funkenflug ihn speist (Trostpreis und
  Modul-Energie nutzen ihn auch — dann bleibt er und verliert nur die Runen-Quelle).
- Die Streulicht-Schleife am Ende von `apply_take_effects`.

Kein Spielstand: Ids werden hart umbenannt, keine Migration.

## Die Zeichen (Glyphen)

`Rune.glyph_lines` zeichnet Figuren aus Strichen in Seiten-Koordinaten (0..1, y nach unten),
das passt zu Futhark — nur gerade Striche. Neue Ids `GLYPH_EHWAZ`, `GLYPH_ALGIZ`,
`GLYPH_JERA`, `GLYPH_PERTHRO`; die alten fünf sterben (Schild bekommt Algiz statt Othala).
- **ᛖ Ehwaz:** zwei Stäbe links/rechts, oben zu einem „M“ verbunden.
- **ᛉ Algiz:** ein Stab, zwei Zweige von der Mitte nach OBEN.
- **ᛃ Jera:** zwei gegeneinander versetzte Winkel (oben links „<“, unten rechts „>“).
- **ᛈ Perthro:** ein Stab, oben und unten je ein Winkel nach rechts geöffnet (Becher).
Jede Figur muß um die Ziffer des 3D-Würfels herumlaufen (Mitte frei bzw. dünn) — die
Sichtprobe `tools/godot_face_card_probe.gd` und ein Würfel-Bild prüfen das.
`test_rune_geometry.gd`/`test_rune_visuals.gd` gelten weiter (Kasten, Rand, Gewichte).

Farben (`tint`) nach der Wertungsart-Regel: Echo weiß (bleibt), Schild orange (bleibt),
Ernte CYAN (es wächst Basis — `TRAIL_BASE_COLOR`), Los Glück-Grün (`HubView`
`STAT_LUCK` #9dff6b — gegen Geld-Grün `CasinoStyle.MONEY` in der Sichtprobe prüfen; ist es
zu nah, Gold des Glückswürfels). Bewegungs-Profile: Echo `MOTION_ECHO`, Schild
`MOTION_EMBER`, Ernte `MOTION_SCATTER` (Korn fällt), Los `MOTION_SPARK`.

## Der RUNENSTEIN (Datenträger)

Heute: `DataCellView.CARRIER_*` Rune = Tontafel „Keilschrift“ (`data_clay_tablet.glb` aus
`tools/blender_data_media_real.py` `tablet_keilschrift`), das Karten-Paket = TONHÜLLE
(`card_pack_rune_<n>.glb`, `tools/blender_card_pack_media.py`), das Magazin-Tray = STEINBETT
mit Sandstein-Wulst (`MagazinTrayDress`, `RUNE`).

Neu, nach der Arbeitsweise der Datenträger (Blender-Entwürfe → Spieler-Wahl):
1. **Entwürfe:** drei Runenstein-Fassungen in `tools/blender_data_media_real.py` (z. B.
   GRANIT dunkel mit eingeschlagenen Zeichen, SCHIEFER-Platte mit Bruchkante, POLIERTER
   BASALT mit Lichtfugen), Bilder nach
   `E:/Generated Images/Fumble/runenstein_<datum>/`. Regeln bleiben: Umriß der liegenden
   Karte, Netz an DERSELBEN Stelle, Dicke ≤ 0,1512, unter `NET_PROUD`, die Platte leuchtet
   nur so hell, daß sie ihre Form zeigt (`CARRIER_BODY_GLOW`), leere Netz-Zellen mit dem
   abgedunkelten Sorten-Saum. Statt Keilschrift tragen die freien Flächen eingeschlagene
   Futhark-Zeichen (dekorativ, matt — hell ist allein das Netz).
2. **Spieler wählt**, dann Export `data_rune_stone.glb` (alter Name stirbt), Rollen
   wie gehabt (`Kerbe` → `Zeichen`).
3. **Paket:** die Tonhülle wird ein Steinpaket im gewählten Stein (drei Entwürfe in
   `tools/blender_card_pack_media.py`, Export `card_pack_rune_2..6.glb`).
4. **Tray:** das Steinbett verliert den Sandstein-Ton und nimmt den Stein des Trägers;
   Keil-Kerben → eingeschlagene Zeichen (`MagazinTrayDress`, `frame_material(RUNE)`).
5. Die Sortenfarbe der Runen-Karten (Gelb) bleibt — die Farbe meint die Sorte.

## Texte und Doku

- `Rune.describe`/Beschreibungen, `FaceCardView.RUNE_EFFECTS` (ein Eintrag je Rune, Test
  verlangt es), `Lexikon` (vier Einträge, die alten drei fort), Laden-Texte der Gravuren
  (`Engraving.RUNE_RARITY`).
- `CLAUDE.md`, `scripts/core/CLAUDE.md`, `scripts/data/CLAUDE.md`,
  `scripts/table/CLAUDE.md` (Data-Cells/Magazin: Tontafel → Runenstein), Gedächtnis-Notiz
  `fumble-data-media`.
- Charms: Stichel-Text „Runen wirken doppelt.“ stimmt jetzt; Leuchtfarbe und Glasglocke
  unverändert. Prüfen: Charms/Klauseln/Seelen, die Funkenflug, Streulicht oder Kehrseite
  nennen (grep nach den Ids und den deutschen Namen).
- Simulation `tools/sim/sim_run.gd`: Runen-Ids nachziehen.

## Wellen

1. **Logik** (core/data, Tests): Ids, Wirkungen, Tod der drei, Stichel, Ernte, Los.
   `-gselect` auf die berührten Skripte.
2. **Zeremonie + Texte** (scene_root, ui/): Ernte-Licht, Los-Licht, Face-Card, Lexikon,
   Glyphen. Boot-Check.
3. **Runenstein**: Blender-Entwürfe → Spieler-Wahl → Export, Paket, Tray.
Am Ende EIN Suiten-Lauf, Boot, Sichtprobe Würfel + Face-Card + Magazin.

## Offen

- Ernte je Nahme vs. je Auslösung (gewählt: je Nahme; je Auslösung wäre eine spätere
  Charm-Wirkung).
- Los-Tempo: nach der Simulation entscheiden, ob „einmal je Runde“ bleibt.
