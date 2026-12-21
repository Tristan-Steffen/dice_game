# table/ — Körper auf dem Tisch, Kamera, Tisch-Display, Bühnenmaschinerie und Licht

Hier wohnen die 3D-Körper, die Anzeige (`TableScreen`), die Hebebühnen, die Licht-Adern, die Kamera und der Ton. Körper lesen weder `GameRun` noch Fenster: `scene_root` reicht ihnen Zustände und Weltpunkte, die ein Fenster aus `ui/` in Display-Pixeln gemeldet hat.

## Regeln für jeden Körper
- **Aufbau**: `setup(...)` baut nur bei neuem Grundriß, `seat(state, hard)` ist der EINE Schreiber und schreibt nur den Wechsel, `settle_hard()` ist der harte Weg. Der Endzustand steht, bevor gefahren wird.
- **Der Tisch beleuchtet nichts.** Jede Fläche leuchtet selbst (Emission, unbeleuchtet oder mit festem Schlüssellicht im Shader). Metall ohne Umgebung liest schwarz, ein Kanal über der Bloom-Schwelle blüht: Ruhelicht bleibt darunter, nur Blitze gehen darüber. Echte Lampen sind knapp, denn der Compatibility-Renderer deckelt Lichter je Netz.
- **Nie zwei Flächen in einer Ebene**: sie streiten im Tiefenpuffer und flimmern. Was liegt, ruht `LiftShaftView.FLOOR_CLEAR` über der Fläche; Säume, Bänder und Schrift stehen eine Haaresbreite vor.
- **Durchsichtiges** sortiert der Renderer nach der Mitte des Netzes: liegen zwei Scheiben fast gleichauf, braucht es `render_priority`, und Glas schreibt keine Tiefe.
- **MultiMesh liest kopflos nichts zurück**: Schwärme führen ihre Zahl selbst (`slats_shown()`, Meta `boxes`), Tests fragen das.
- **Modelle aus Blender**: Flächen finden ihr Material über den NAMEN des Blender-Materials bzw. Knotens. Nach einem Export einmal `--import`. Eine GLB-Ressource liegt im geteilten Cache: nie ihre Materialien ändern, immer einen Override darüberlegen.

## Das Tisch-Display (`TableScreen`)
- Ein `SubViewport` (`RESOLUTION`, HDR-2D) wird von `attach_to` als Textur auf die Tischfläche gelegt (`screen_glass.gdshader`). Die ovale Platte des Tisch-GLB wird dabei durch ihren Hüllquader ersetzt, sonst fehlten die Ecken.
- **Achsen**: Bild-rechts = Welt +Z, Bild-oben = Welt +X. Nur `world_to_pixel`, `pixel_to_world` und `pixels_per_world` rechnen um; niemand schreibt eine eigene Abbildung.
- **`LAYOUT_SIZE` gegen `RESOLUTION`**: die Anzeige ist rechts um `EXTRA_RIGHT` länger als das Layout-Maß. Mitten und alte Ränder messen an `LAYOUT_SIZE`, sonst rutscht der Tisch. `attach_to` verlängert die Fläche genau einmal (Meta `DISPLAY_LAID`).
- Ohne `SubViewportContainer` weiß die Anzeige nicht, daß der Zeiger in ihr ist: `scene_root` schickt beim Aufbau einmal `NOTIFICATION_VP_MOUSE_ENTER`, sonst hovert nichts.
- `window_style()` ist DER Fenster-Stil. Nur echte Fenster (Grube, Wertung, Zielbalken, Hub) stehen in `_sync_reflection_windows`; Bauteile mit eigenem Körper (Theke, Werkstatt, Wett-Tresen, Chip-Tray, Kombi-Chips) nicht — das Deck läuft unter ihnen durch. Nach jedem `place_…` neu rufen.
- Die Fenster sitzen über `place_…` (`place_hub`, `place_pit_window`, `place_side_bet_window`, `place_secret_shop_window`, `place_workshop_window`, `place_press_bench`, `place_treasure_window`, `place_expansion_field` (meldet nur die Deck-Rechtecke), `place_opening_window`), gerufen aus `scene_root`.

### Die Maus
- `scene_root._forward_screen_mouse` schneidet den Kamerastrahl mit der Tischebene und schiebt ein geklontes Ereignis per `push_input` hinein. Das gilt in jeder Kamera-Lage. `relative` wird aus dem letzten Display-Pixel neu gerechnet; Rechtsklicks werden nie weitergereicht.
- **Nicht alles liegt auf Y = 0**: `pixel_from_ray` mißt in der Wurfgrube auf ihrem versenkten Boden (`set_sunk_pit`) und über erhöhten Decks auf deren Höhe (`set_raised_floor(rect, lift, key)`: Sockel der Theke, Sockel der Prägebank). Wer etwas erhöht baut, meldet es dort, sonst greift der Zeiger daneben.
- `scene_root._screen_forwards_pixel` sagt nur die REIHENFOLGE: Titel, Modul-Einbau und Paket-Öffnung sind modal, dann Grube, Wett-Tresen, Theke, Werkstatt, Hub. Die Feinregel steht einmal in `window_takes_pixel`: Bewegungen nimmt das ganze Fenster; Klicks von fern nur ein echtes Bedienteil (`interactive_under`), an der eigenen Station auch die leere Fläche; während einer Kamerafahrt nichts.
- Theke und Werkstatt lassen den Klick von fern durchfallen, er wird zum Zoom. Physische Griffe auf dem Tisch fragen `CameraRig.felt_pick_live(station)`, Klickzonen (`_add_click_zone`, `_screen_zoom_zone`) liest `_ray_pick`.
- Tests: `test_table_screen`, `test_window_takes_pixel`, `test_interactive_under`.

### Die Löcher
- Ein Loch ist ein Platz in `TableScreen` (`PIT_…`, höchstens `MAX_PITS`): die Shader verwerfen dort die Anzeige, darunter steht ein Körper. `MAX_PITS` muß gleich sein in `table_screen.gd`, `screen_glass.gdshader` und `display_skin_holes.gdshader`.
- `set_pit` (Display-Pixel) und `set_lift_pit` (Weltmaß) schneiden, `clear_pit` schließt; `_sync_pits` ist der EINE Schreiber und speist Glas und alle gelochten Häute aus DERSELBEN Liste.
- Stehende Möbel gehören in `PERMANENT_PITS` (Wurfgrube, Theken-Wannen und -Gräben, Chip-Tray, Akku-Schacht, Wett-Halter); `clear_lift_pits` schließt alles andere. Ein offen vergessenes Loch ist der schlimmste Rest: jeder harte Weg schließt seines (`pit_open` ist die Prüffrage).
- Feste Bahnen: je Wett-Plot `side_bet_pit(i)`, dazu `PIT_PAYOUT`, `PIT_POOL`, `PIT_CHARM`, `PIT_BAG`.
- Der Eckenradius eines Lochs kommt von seiner Fassung (Display-Pixel), sonst blitzt die Ecke.

### Die Häute
- `display_skin()` zeigt auf einem Körper das ECHTE Bild der Anzeige an seiner Stelle, gerechnet aus der Weltposition statt aus UVs. Darum ist eine bündige Plattform nicht von der Anzeige zu unterscheiden und nimmt beim Sinken ihr Stück Bild mit. EIN Material für alle Plattformen.
- `holed_skin(skip)` ist dasselbe Bild samt allen Löchern außer dem eigenen; `sunk_floor_skin()` trägt den Boden der Wurfgrube. Jede neue Fläche, die Anzeige zeigt UND Löcher haben kann, nimmt eine gelochte Haut, sonst stehen Schächte unter einem geschlossenen Bild.
- `deck_glass_skin()` zieht aus dem eigenen Viewport der Glas-Ansicht. Er ist nicht HDR und durchsichtig, nur so gibt es echtes Alpha je Pixel. Seine Auflösung wird an der Bildschirmdichte der Kamera gemessen (`scene_root._deck_glass_resolution`).
- Ein SubViewport hat keine Mips: wer ihn schräg oder klein zeigt, braucht lineare Filterung und eine passend kleine Auflösung, sonst grieselt die Schrift.

### Die Spiegelung (`ScreenReflection`)
- Es gibt kein SSR: eine gespiegelte Kamera rendert nur, was `mark_reflective` trägt, und das Glas blendet es in den Fenster-Rechtecken ein.
- Was im Tisch VERSENKT ist, spiegelt nicht (`set_reflective(root, false)`, z. B. der geparkte Vorrat), sein Bild geisterte sonst über der Fläche. Aus ist sie im Titel und in der Werkbank-Nahsicht (`_sync_screen_reflection`). Test: `test_screen_reflection`.

## Das Deck (`PcbDeckView`)
- Eine nachtgrüne Platine, einmal nach dem Aufbau gebacken (`scene_root._bake_deck_soon` → `TableScreen.bake_deck`) und von `table_pcb.gdshader` gezeigt. Im Spiel wird nicht nachgebacken: ein neues Möbel muß in `deck_furniture` stehen, und was später wächst (die Port-Leiste), hält seinen Platz über `reserved` frei.
- Gemalt werden Massefläche, unbestückte BGA-Felder und Bestückungsdruck um die Möbel aus `deck_furniture`. Es gibt keine Zier-Leiterbahnen: jede sichtbare Verbindung ist eine Ader, auf der etwas reist.
- Was sich fast berührt, wird zu EINEM Bauteil verschmolzen; wer eine eigene Art trägt (`KIND_…`), steht für sich. `KIND_MARKET` heißt: hat einen eigenen Körper, kein Druck darum.
- `set_deck_quiet_rects` hält Felder glatt (höchstens `MAX_QUIET`, gemeldet aus `scene_root._place_workshop_strip`). Test `test_pcb_deck_view`, Probe `tools/godot_pcb_deck_probe.gd`.

## Licht: Adern und Kometen
- `LedStripView` ist eine Ader: ein Bündel aus `TRACKS` Zügen unter dem Lack (Kombi-Netz `RAIL_TRACKS`, ein Stich einer). Ecken schneiden `PcbDeckView.chamfer`/`track_line` für Ader UND Komet gleich; T-Stücke zeichnet `knot_lines`. `TracePulseView` ist das Paket, das darauf läuft.
- **Alles Licht fährt gleich schnell** (`_travel_time`); jede Komet-Funktion LIEFERT ihre Laufzeit, der Aufrufer zeigt erst bei der Ankunft. Gebucht ist dann längst.
- **Licht quert kein Fenster**: `_route_via_strips` fährt von Ader zu Ader und dazwischen am Fensterrahmen entlang (`_border_route`, die kürzere Seite). Ohne verlegte Ader (Tests) bleibt die Gerade.
- **Der Haupt-Bus** (`link_main_bus`) hängt alle Geräte rechts der Grube an den Hub: Wett-Tresen, Chip-Tray, Akku-Bank. Grube und Hub sind ein Körper (`_hub_joined()`), darum steht nur `main_bus_tail` rechts; `main_bus` ist dann unsichtbar. Wer ein Gerät versetzt, verlegt neu.
- `led_strip`, `treasure_strip` und `pit_hub_strip` sind nur Träger von Pfaden für Kometen, sie zeichnen nichts.
- **Der Kombi-Bus** (`_lay_combo_wiring`) ist ein Ring um das Chip-Feld samt einer Senkrechten je Spaltenlücke; jeder Pin hängt mit einem Stich an der nahen Spur. Adern von außen enden auf seiner äußeren Spur. Liegt seine rechte Außenschiene unter der Wertung, steigt der Strang zur Wertung senkrecht auf ihr hinauf (`_combo_exit_under_score`), sonst kreuzte er die linke Expansion. `wiring_paths_to_cell(i)` liefert vier Wege gleicher Laufzeit.
- **Der Projektor-Bus** (`relink_charm_strips`) hat an ALLEN Ports ein Kontaktfeld, auch an leeren; der Stamm verläßt die Schiene mittig in die Wertung.
- **Lieferungen ins Lager** (`pack_delivery_comet`) fliegen als Meteor-Bogen ohne Ader, weil dorthin keine reicht; aus der Theke (`secret_delivery_comet`) erst über die Ader in den Hub. Module: `part_delivery_comet`. Geld: `money_comet`, `take_money_comet`, `charm_money_comet`, `shop_refund_comet`. Energie: `energy_comet`, `secret_shop_pay_comet`.
- Tests: `test_led_strip_routing`, `test_table_screen`. Probe `tools/godot_bus_style_probe.gd`.

## Hebebühnen (`LiftShaftView`)
EIN Schacht für alles, was der Tisch präsentiert oder einzieht. Instanzen in `scene_root`: Vorrat, Wett-Plots, Auszahlungs-Ablage, Charm-Verkauf, Modul-Paket.
- **Aufbau**: hinten (+X) liegt der Eingang, vorn (−X) der Ausgang, jeder mit Sturz und geschlossenem Hohlraum. Die Platte trägt `deck_skin` (gemeldet, meist `display_skin()`), die Wände die Haut aus `order_skin` (Welt-Triplanar). Die nackte Schnittkante bleibt ohne Rahmen; das Randlicht sitzt innen (`glow_rim`, aus bei Charm und Modul-Paket).
- **Fahrpläne**: `run_cycle` (Auftritt), `run_swap` (alte Ware vorn hinaus, neue von hinten herein, EIN Band-Schritt), `run_exit` (Abgang), `run_take` (die Sektion senkt sich MIT dem Stück, es fährt hinten ab). Jede Fahrt ist EIN Tween für Platte und Ware; zwei getrennte liefen auseinander.
- **Der PARK** ist ein Endzustand: Loch offen, Ware sichtbar am Grubenboden. `run_park` fährt hin, `run_rise` hebt auf, `run_leave_park` räumt von unten, `park_hard` stellt ihn jederzeit her.
- Wer den Zustand von außen hart schreibt, geht einer laufenden Fahrt aus dem Weg (`riding()`), denn sie schreibt ihn selbst.
- **Tiefe**: `standard_depth()` mißt am höchsten Stück (`content_depth`). `travel_share` läßt zum Ein- und Ausfahren TIEFER sinken als den Park: sonst erscheint wartende Ware im offenen Loch der Nachbargrube. Das brauchen die Wett-Plots (`BET_PIT_DIVE`).
- **Hohlräume** dürfen nicht in die Nachbargrube ragen: `cavity_reach` und `front_cavity_reach` melden, was frei ist, `REACH_CLEAR` hält die Stirnwand aus deren Wandebene. Zu weit gemeldet, steht ein schwarzer Balken in der Nachbargrube; `scene_root._bet_cavity_reach` und `_pool_cavity_reach` rechnen es.
- **Der SCHIRM** (`order_cover`) sind zwei Glasflügel aus den Seitenwänden über der geparkten Grube, nur auf Bestellung. Er trägt entweder eine Aufschrift (`order_cover_goal` steht, der Zeiger blendet auf `order_cover` um) oder eine Anzeige (`order_cover_skin`). Das Ein- und Ausblenden führt `_process` je Bild: der Wirt fragt je Bild, ein neu gestarteter Tween käme nie an.
- Die Schachttextur `PIT_SKIN` schließt senkrecht nicht nahtlos, ihre Oberkante liegt auf Welt-Y 0; sie braucht Mipmaps und anisotrope Filterung.
- Tests `test_bench_ride_pit`, `test_vitrine_geometry`.

## Wurfgrube und Hub: ein Körper
- **Die Fassung** baut `scene_root._setup_chip_frames` aus `ChipFrameView`: EIN Deckelrahmen um Grube ∪ Hub (`setup_spreader`), darin die Grube als Schacht (`setup_pit_well`): links, oben und rechts setzt die Wand die Innenkante des Deckels fort, unten trennt ein niedriger Sims. Der Boden liegt `DicePit.FLOOR_DROP` tief und trägt `sunk_floor_skin()`.
- `_hub_grow()` zieht den Hub bis an die Gruben-Unterkante; die Fenster sind dort offen gefügt (`place_pit_window(..., joined)`, `HubView.joined_top`).
- **Die Physik** gehört `DicePit` (`dice_tray.gd`): Boden und hohe unsichtbare Wände auf der Innenkante des eckigen Metall-Schachts (`set_shaft`, aus `scene_root._setup_chip_frames`), in Segmenten (`WALL_SEGMENT`); das Kraftfeld darüber ist unsichtbar, bis ein Würfel trifft (`flash_wall`). Im Schacht liegt ringsum gleich breit ein Graphit-Rahmen (`RAIL`); die MULDE darin ist eine Superellipse (`OPEN_HALF_X/Z`, `OPEN_POWER`) und das Fenster der Grube. Das Glas liegt bündig im Rahmen, nur `FLOOR_DROP` unter der Tischfläche (`COVE` ist null, `PLAY_HALF_X/Z`, `play_half_width`). Wurf, Wirbel und Reihen zielen auf die Spielfläche; ausrollen dürfen die Würfel bis an den Schacht. Was auf dem Glas steht, bleibt im Oval: `TableScreen.pit_half_width_px(y)` sagt, wie breit das Glas auf einer Bildhöhe ist; das Fenster der Grube malt weder Grund noch Rahmen. Der Lockruf ist nur das Schild im Boden (`TableScreen.set_pit_beckon`), die Wände leuchten dabei nicht.
- **`DiceShell`** ist der Würfel-Wirbel vor dem Wurf: er nimmt gezogene Würfel auf (`capture_die`), kreist (`play_shuffle`), kippt aus (`play_release`, Signal `poured_out`). Die echten Würfel übernehmen seine `release_states()` samt Drehung.
- Taumel-Würfel sind vorgebaut und geparkt (`_prewarm`), denn sechs Neubauten in einem Bild ruckeln. Ein skalierter RigidBody ist in Jolt tabu: skaliert wird nur die Optik, die Kollisionsbox direkt gebaut. Tests `test_dice_shell`, `test_dice_throw_carry`.
- Wie hoch die Fläche unter einem Punkt liegt, sagt `scene_root._table_y_at`.

### Anzeige der Grube
- Knöpfe, Neuwurf-Regel und Hand-Zähler schreibt `scene_root._sync_pit_decision` über `set_pit_decision`, `set_pit_rule`, `set_pit_hand`; die Regeln dazu stehen in `scripts/ui/CLAUDE.md`. Die Wurzel der Knöpfe spannt die ganze Breite: für die Maus zählt nur `pit_actions_hit`, sonst schluckt der Streifen Klicks auf Würfel.
- Die Netz-Karte steht nur unter dem Zeiger (`set_pit_die`, `pit_net_shown`), die Erklärzeile darunter (`set_pit_die_info`).
- **Die Würfelreihe** (`PitRow`): liegende Würfel stehen in der Mitte (`CENTER_X`) oder, solange Datenblatt, Wahl nach dem Boss oder Topf-Karte den Boden brauchen, am oberen Rand (`RAISED_X`). EIN Schreiber `scene_root._seat_pit_row` (je Bild aus `_sync_pit_row`, nie während Wurf und Zählung), Zustand zuerst, ein Klick springt ans Ende, harter Weg `_pit_row_hard` bei Laufwechsel und neuer Hand; Aufreihen, Zählung, Undo und Rückblick lesen `pit_row.row_x()`. Karten in der Grube nehmen ihr Rechteck aus `_pit_card_rect`. Test `test_pit_row`, Probe `tools/godot_grube_wahl_probe.gd`.
- `pit_impulse` schickt eine Welle je verdientem Punkt in der Farbe ihrer Wertungsart. `show_fumble_marks` zeigt nach einem Fumble die verworfenen Würfel als Umrisse.
- `spawn_glow`/`group_glow_color` sind das Leucht-Podest unter gewählten Würfeln; Knoten hält und entsorgt der Aufrufer.

## Die Wertungs-Anzeige
- Zwei Zähler (`PitScoreView`: Basis, Mult), die am Ende verschmelzen (`merge_orbs`) und auf dem Zielbalken als Gesamtzahl stehen. `score_comet` fährt jeden Schritt über `score_route`, der Zähler springt erst bei der Ankunft. `crit_pit_mult` ist der Krit-Einschlag.
- Signale für Ton und Ruckeln: `pit_score_raised`, `pit_crit`, `pit_merge_started`, `pit_total_slammed`, `pit_total_raised`. Abbruch: `reset_pit_score` nimmt auch einen laufenden Krit zurück, sonst schreibt er später seinen alten Wert.
- `set_goal_progress` füllt den Zielbalken je Überladungs-Stufe; die Punkte fließen mit `begin_total_drain`/`set_total_drain` hinein, der Tween gehört dem Aufrufer. Ein Fumble läßt ihn rot aufblitzen (`flash_goal_loss`), die Punkte fallen sichtbar; Energie entlädt er nicht mehr, die Gems zahlt jede genommene Hand.
- **Zuwachs-Zahlen** (`spawn_gain_number`) fallen; Geld aus einem Würfel STEIGT (`rise`). Fallende Zahlen halten vor der Netz-Karte (`_gain_drift`).
- **Augen-Pips** (`spawn_eye_pip`, `scene_root._play_eye_pips`): gewinnt oder verliert ein Würfel Augen, regnen Punkte herein bzw. fallen heraus (`split_eyes`, nur 5 und 1). Rein Anzeige, gebucht ist vorher. Tests `test_eye_pip_view`, `test_score_orbs`, `test_goal_bar_stages`, `test_bank_discharge`.

## Die Kamera (`CameraRig`)
- Eine Station ist ein `Mode` mit einem Ziel (`configure_…_target`, `station_target`), gerechnet aus dem echten Rechteck ihres Möbels (`tilted_fit_distance`: im geneigten Blick messen beide Achsen an den vier Ecken). Übersicht und Titel sind keine Stationen (`is_station`).
- **Rundschauen mit der Maus** gibt es nur, wo kein Fenster das Bild füllt: still stehen Titel, Hub, Werkstatt und Theke (`_tilt_frozen_mode`), Bank und Jukebox schwenken wenig. `set_tilt_locked` sperrt während Gesten und temporärer Rahmen.
- **Freikamera**: der Modus bleibt OVERVIEW. `begin_free` läßt die Lage stehen, `free_step` fährt, das Rad zoomt um den Punkt unter dem Zeiger (`zoom_anchor`), die Grenzen sind die Anzeigefläche. Heim führt jede gewöhnliche Fahrt, auch `zoom_out`, obwohl der Modus schon stimmt.
- **Temporäre Rahmen** wechseln den Modus NICHT: `frame_rect`, `frame_rect_snug` (oben bündig, exakt gelöst), `frame_rect_top` (senkrecht, randvoll). Vorher `camera_pose()` merken, danach `restore_pose()`. So rahmen Glas-Ansicht, Paket-Öffnung und Modul-Einbau. Aus so einem Rahmen zurück an DIESELBE Station geht es nur mit `zoom_to(..., again)`.
- Die GRUBE zielt mittig; beide Expansions neben der Wertung stehen samt Schild in ihrem Bild, darum haben sie keine eigene Station (`scene_root.RIG_STATION` = `PIT`).
- Die Werkstatt hat zwei Stufen: weit (`workshop_wide_origin`: Ober- und Unterkante am Bildrand) und nah (Doppelklick auf freie Fläche, `zoom_workshop_close`); der Modus bleibt derselbe.
- Während einer Fahrt und im Titel nimmt der Tisch keine Bedienung an (`takes_input()`). Test `test_camera_rig`.

## Tischkörper und Bank des Hauses
- **`TableBodyView`** ist die Wanne: EIN Umriß, an dem `_sweep` Profile entlangzieht (Lack, Leder, Pyramiden-Wand, Messing; `table_body.gdshader`). `CONTENT` ist die gemessene Hülle des Inhalts: wächst ein Möbel darüber hinaus, wird sie nachgezogen. Die Rückwand steht direkt hinter den Projektor-Ports; was die Anzeige dahinter noch hat, schneidet `display_cut_x()` ab. Vorn ist die Wand niedrig, damit sie nichts verdeckt.
- In der Ecke oben rechts trägt die Wanne keine Wand: dort steht die Jukebox (`jukebox_corner`). Plan `docs/plan_tisch_noir.md`, Test `test_table_body_view`.
- **`TableBankView`** im freien Band links ist Auslage und BIBLIOTHEK: ein Tablett mit dem Bestand als echte Körper, der Schirm nennt Würfel oder Modul unter dem Zeiger (`item_at` → `show_item`, der EINE Schreiber, je Bild aus `scene_root._sync_house_bank`). Die stehenden Hüllen werden je Material zu einem Netz verschmolzen (`_bake`), sonst kosten sie Tausende Zeichenaufrufe. Test `test_table_bank_view`.

## Wo die Möbel stehen
- Alle Lagen rechnet `scene_root` aus den Nachbarn (`_setup_table_screen`, `_hub_center`, `WorkshopView.drum_layout`), nie aus festen Pixeln. Zwischen Stationen liegt sichtbare Luft, innerhalb einer Station weniger; die Maße sind Konstanten (`SHOP_LEFT_WORLD`, `PressBenchView.SIDE_GAP_UNITS`, `PressBenchView.MATRIX_GAP_UNITS`, `WorkshopView.INFO_GAP`).
- Die Prägebank steht auf einem Sockel und verdeckt aus der Schräge, was hinter ihr liegt: ihre Fuge ist darum breiter als die übrigen.
- Matrix und Lager enden gemeinsam auf der Außenkante des Hub-Rahmens (`hub_bottom`); der Info-Schirm steht darüber, rechts bündig mit dem Lager. Probe `tools/godot_table_air_probe.gd`.

## Der Vorrat: Bühne
Der Vorrat (`DiceTrayView`, Regeln in `scripts/dice/CLAUDE.md`) steht auf EINER Hebebühne, `pool_shaft`; `scene_root._pool_shaft_on` ist ihr EINER Schreiber.
- **Zwei Park-Arten, ein Schacht**: in der RUNDE flach und ohne Schirm (`_pool_park_depth`), die Würfel ragen knapp heraus (`POOL_SEATED_PROUD`); unter der GLAS-ANSICHT tief, mit Schirm und Anzeige-Haut. Wer die Art wechselt, geht durch diesen Schreiber.
- **Der Träger steht** die ganze Runde auf der Grubensohle; Sitz i ist Stapel-Eintrag i, was in der Grube liegt oder heimfliegt, ist Lücke (`_carrier_seats`, `_die_out`). Ein von Phönix oder Bumerang angehängter Block sitzt auf seinem eigenen Platz (`_seat_of`, `_round_seat_count`). Nur Sitze, die noch gezogen werden, leuchten (`_seat_pending`).
- **Der HEIMWEG** (`_fly_dice_home`, je Hand-Ende aus `_discard_pit` bzw. `_send_pit_home`): die liegenden Würfel heben ab und fliegen gestaffelt von links im Trage-Bogen auf ihren Sitz; der Sitz zeigt den Würfel erst bei der Landung. Ein Linksklick springt ans Ende (`_skip_dice_home`), der harte Weg ist `_dice_home_hard` (auch beim nächsten ersten Wurf).
- Nach der Runde wartet `_play_tray_return`, bis alle daheim sind, dann hebt die Plattform den Träger. Der EINE harte Weg für alles ist `_reset_tray_stage_hard`.
- Schlitten und Würfel fahren als Mitfahrer MIT der Platte; solange `slot_riding` gilt, schweigt der Takt des Trays. Die Spiegelung ist aus, solange er unten ist.
- Tests `test_pit_carrier_stage`, `test_blocks`; Probe `tools/godot_pool_blocks_probe.gd`.

### Die Glas-Ansicht
- Ein Doppelklick aufs Pool-Feld (`_try_pool_double_click`) versenkt den Vorrat tief, der Schirm fährt zu und trägt das Raster aller Würfelnetze (`DeckGlassView`, ui/). Die Kamera schaut temporär senkrecht darauf. Ein Tipp fährt an die Werkstatt, ein Zug tauscht zwei Würfel im Block, der Rechtsklick schließt.
- Das Raster wohnt im eigenen Viewport: `push_deck_glass_input` rechnet den Zeiger um, VOR der gewöhnlichen Weiterleitung. Auch der Rechtsklick wird vorher abgefangen, der Viewport schluckte ihn sonst.
- Es darf nur stehen, solange der Vorrat stehen dürfte; Rundenbeginn und Laufwechsel schließen hart (`_settle_deck_glass_hard`).
- Die versenkten Würfel sind derweil stumm (`_sync_pool_die_effects`): Seelen-Funken und Lichtlachen zögen sonst durch den halb durchsichtigen Schirm. Was über einem Loch lesbar sein muß, deckt SELBST; milchiges Glas genügt gegen leuchtende Ziffern nicht.
- Test `test_deck_glass_view`.

### Der Ladestreifen
`PoolFeederSled` (fährt mit dem Tray) und `PoolFeederFrame` (steht auf dem Deck), abgeglichen je Bild in `scene_root._sync_pool_feeder`.
- **Schlitten**: je Reihe eine KASSETTE = ein Block: Nummernschild, sechs Fassungen mit Kontaktleisten. `feeder_state` rechnet rein je Sitz EINEN Zustand (da, nächster, gewählt, Ersatz, leer), `seat` schreibt ihn, `set_row_states` die Reihen.
- **Der Würfel rastet ein** (`set_held`): ruht er in der Fassung, schnappen Federkontakte an seine Seiten; hebt er ab, gehen sie zurück. Signal `latch_moved` gibt den Ton, hart gesetzt bleibt es stumm.
- **Der Block wird am NUMMERNSCHILD gegriffen** (`label_row_at`): ein Zug von Reihe zu Reihe tauscht die Spielreihenfolge; der Reiter der Bank-Reihe steht golden (`_block_shown_rows`). Gebucht wird zuerst, dann spielt `swap_rows` den Kran; nie stehen zwei Schalen auf einer Höhe. `carry` ist der EINE Schreiber des Griffs.
- **Das Schild wechselt die Seite** (`set_label_side`): an der Werkstatt steht es rechts, zur Bank hin, sonst links. Die Sitze gleiten dabei mit; nur ein ganz stehendes Schild nimmt den Tipp.
- **Die Würfel folgen ihrer Kassette im SELBEN Bild** (`row_posed` → `scene_root._on_feeder_row_posed`), sonst schwimmen sie hinterher. `feeder_state(..., first)` setzt den nächsten Sitz nach dem Stapel, nicht nach dem ersten sichtbaren. Der Block, den Überspannung aussetzen läßt, steht als Reihe rot (`ERSATZ`, im Laden schon der der nächsten Runde; `_sitting_out_row`), Treffer einer Entladung neben der Bank blitzen ihre Reihe kurz an (`_vorrat_flash`). Gezogen wird am aussetzenden Block vorbei (`_next_live_draw`, `_blocks_left`).
- **Rahmen**: Lack-Rand, Kopfleiste mit Pfeil je Spalte (der nächste leuchtet), Zähler. `footprint` ist das Maß, an dem die Nachbarn messen.
- Unter dem Raster ist alles stumm (`set_muted`). Test `test_pool_feeder`, Proben `tools/godot_pool_feeder_probe.gd`, `tools/godot_block_tray_probe.gd`.

## Die Prägebank (`PressBenchBody`)
Der Körper unter `PressBenchView`; Regeln von Brett, Plan und Geist in `scripts/ui/CLAUDE.md`, der aufgeklappte Würfel `DieBloom` in `scripts/dice/CLAUDE.md`.
- Ein SOCKEL trägt das Brett: je Würfel eine Spalte (Fassung der Seele, sechs Kontaktbetten, Nummernschild), sechs Buchten, Bucht = Brett × 6 + Spalte. In seiner Front sitzen mittig die vier LESER: oben auf dem Band ein Fenster, darunter Schlitz, Lampe und Klemme. Die Tasten ANWENDEN, ENDZIFFER, ENTLADEN, die Block-Leiste (`block0`…) und FERTIG liegen daneben auf dem Tisch; ENTLADEN steht nur mit dem Entlader und trägt einen violetten Saum, hell solange an (`seat` mit `discharge_key` {shown, on}, `discharge_key_state`). Über dem Sockel mißt der Zeiger auf seiner Höhe (`set_raised_floor`).
- **`seat(state)`** schreibt Buchten, Leser und Reihen-Marken, je Bild aus `scene_root._sync_bench_body`. Das Leser-Fenster zeigt die Form so gedreht wie auf dem Brett.
- **Die Seele**: `set_soul_preview` zeigt den Geist einer Seelen-Karte in der Fassung (`_sync_bench_souls`), `ignite_soul` zündet sie beim Einschlag.
- **Die Würfel** gehören `scene_root._sync_bench_dice`: sechs `DieBloom` für den Block des Tisches (`_bench_bay_dice`, je Bild nach `sync_rows`); sie fliegen vom Vorrat her, klappen auf und legen sich in ihre Spalte; seine Reihe im Vorrat bleibt leer. Wer die Bank verläßt, klappt erst zu, dann fliegt er; sein Ziel folgt gleitenden Sitzen. Ein Tausch läßt den offenen Würfel in seine neue Spalte gleiten (`_slide_bloom`).
- Der EINE harte Weg ist `_bench_dice_home_hard()`. Gerufen wird er überall, wo die Sitze gebraucht werden: Rundenbeginn, Wurf, Raster, Laufwechsel. `_bench_dice_allowed` sagt, wann sie liegen dürfen.
- **Die Platten** schreibt `_sync_bench_plates` aus `bay_state(board, slot)`: neue Ziffern grün, der Geist hebt und säumt (der Spiegel halb so hoch, `BENCH_MIRROR_LIFT`), ungültig rot, Heftung gold, ENTLADEN als violetter Schimmer, die in der Matrix überfahrene Zelle cyan. Unter dem Geist leuchtet der Körper die ganze Form samt Fugen aus und säumt ihren Umriß (`seat` mit `ghost` aus `ghost_area`, pulsend; ungültig rot).
- **Die Riegel in den Lesern** schreibt `_sync_bench_stamps`; hart `_bench_stamps_home_hard`. Ein Rechtsklick auf einen Leser zieht seinen Riegel heim, über dem Brett dreht er (`_bench_right_click`).
- Tests `test_press_bench_body`, `test_reader_soul_and_clamp`; Proben `tools/godot_press_bench_game_probe.gd`, `tools/godot_bench_switch_probe.gd`, `tools/godot_die_unfold_game_probe.gd`.

## Der Riegel (`StampStick`)
Der EINE Körper jedes Stempels, überall gleich groß (`LENGTH` × `WIDTH` × `THICK`). Plan `docs/plan_stempel_riegel.md`.
- Auf dem Deckel: je Ladung eine Lampe, der EINE Wert (`word_of`) und die Mini-Form. Ihr Raster ist auf den UMRISS der Form zugeschnitten (`fit_pitch`), sonst liest eine kleine Form winzig. Ein Material-Stempel der Stufe 2 (`level_of`) trägt je Pixel eine hellere Terrasse in den Maßen des Würfels (`pixel_boxes`, ebenso Lager-Fenster, Leser und Sichtfenster der Paket-Hülle). `set_pack` ist der EINE Schreiber.
- **Lagen**: `basis_flat` längs, `basis_across` quer (freies Ende Bild-rechts; Wert und Form lesen trotzdem aufrecht), `basis_plugged` im Leser, `basis_stored` schräg im Lager-Schlitz. Als Ware liegt er in einem BETT (`bedded`, `stick_of`).
- **Einstecken heißt abschneiden**: `set_clip` gibt eine Weltebene an `stick_skin.gdshader`, dahinter ist er fort. So steckt er in Pult und Sockel, ohne daß dort ein Loch im Tisch wäre. Ein neues Teil am Riegel muß dieselbe Ebene tragen, sonst schwebt es weiter.
- **Wege**: `arc_to` (Trage-Bogen), `slide_to` (gerade hinein), `burn_out` (leer), `dematerialize` (nicht gewählt), `settle` (hart). `arc_hump_cap` deckelt den Bogen, sonst schwingt er bei kurzen Wegen hinter das Ziel.
- Test `test_stamp_stick`, Probe `tools/godot_stick_welle3_probe.gd`.

## Das Lager (`StampStoreBody`)
- Die SPEICHERBANK: ein Pult mit `StampStoreView.ROWS` × `COLS` Schlitzen; je Platz steckt ein Riegel schräg, davor ein Fenster mit Form und Wert (`write_mini`). Kein Loch im Tisch: der Riegel wird am Taschenboden abgeschnitten (`clip_plane`).
- `seat({slots})` schreibt Fenster und Auszug: der überfahrene Riegel fährt heraus (`OUT_PEEK`), `slot_pose` ist seine Lage. Welcher Stempel wo steckt, sagt allein das Fenster.
- In `scene_root` ist `_sync_store_stamps` der EINE Abgleich, `_store_stamps_hard` der harte Weg. Ein Riegel, der auf der Bank steckt, FEHLT hier; er wechselt mit `_take_store_stamp`/`_give_store_stamp` den Besitzer, es ist derselbe Körper.
- **Ankünfte** haben EINE Landung (`_land_pack_in_store`): der gekaufte, gewählte oder geschenkte Riegel fliegt selbst (`_fly_stamp_home`), eine Lieferung des Tisches kommt als Komet und der Riegel erscheint erst dann. Der Laufwechsel räumt alles in `_drop_data_cells`. Ist das Lager voll, warten freie Lieferungen in `GameRun.store_waiting`.
- Test `test_stamp_store_body`.

## Die Theke (`SecretShopBody`, `ShopPlaceBody`)
EIN Bauteil: hinten das Gehäuse mit INFO-DISPLAY und Tasten, davor das REGAL (Charm- und Paket-Wannen), vorn unter der Thekenleiste die zwei SCHUBFÄCHER des Schwarzmarkts. Grundriß `SecretShopView.UNITS`/`PARTS`, Plan `docs/plan_laden_theke.md`.
- **Höhen**: das Regal steht auf einem Sockel (`DECK`), die Schubfächer laufen versenkt in Gräben (`SINK`, `trench_rect`, Dauer-Löcher). Nur so paßt der hohe Projektor unter das Maul. Der Sockel ist voll bis auf die Schächte der Wannen (`set_pads`).
- **Die Wanne** (`ShopPlaceBody`): Schild vorn, Schacht, Rolltor. Das Tor liegt BÜNDIG, die Ware steht ganz darunter (`well_for`, `ware_top`). Wannen-Löcher sind Möbel (`SHOP_BAY_PITS`), ausgekleidet von `CardRecessView`.
- **Der Warenwechsel geschieht unter dem geschlossenen Tor** (`restock`: zu, `on_closed` tauscht Ware UND Schild, auf). Ein Abbruch holt den Wechsel nach, nie bleibt altes Schild über neuer Ware. Verkauft, leer oder Laden zu heißt Tor zu (`wanted_shut`).
- **Schreiber in `scene_root`**: `_write_shop_packs` (mit Auftritt gestaffelt, sonst hart), `_write_shop_places` (Schilder), `_sync_shop_charm_disks` (Disketten im `CharmProjectorView`, Hologramm nur bei offenem Tor), `_sync_secret_body` (Fächer). `_shop_selling()` sagt, ob das Regal verkauft. Laufwechsel: `_drop_shop_packs`.
- **Ein Schubfach ist EIN Stück** aus Schale, Nase und Neuwurf-Taste. Eingefahren reicht es hinter das Gehäuse, dort schneidet `secret_shop_skin.gdshader` jede Haut an einer Weltebene ab (`clip_plane`). Neue Teile eines Fachs brauchen diese Haut (`_skin` mit `clip`), sonst stehen sie hinten heraus.
- **`seat(bays, hard)`**: wechselt die Ware, fährt das Fach mit der alten ein, tauscht drinnen, fährt mit der neuen aus (`_advance`; ein laufender Schritt endet erst). Ungesehen wird hart gesetzt. Vor dem ersten Kassieren bleiben die Fächer zu.
- **Verkauft**: Licht-Ware fährt mit dem Fach ein, dann startet das Licht an `front_point`; Trage-Ware verläßt das Fach als derselbe Körper (`release_ware`), das leere Fach fährt ein. Das Hologramm eines Projektors steht nur bei ganz offenem Fach.
- **Das INFO-DISPLAY** hat seinen eigenen SubViewport (`mount_info`, VOR `setup` rufen) und spricht für jede Ware (`scene_root._sync_secret_info`); `info_pixel` rechnet den Zeiger für die Netz-Zellen um.
- Tests `test_secret_shop_body`, `test_shop_place_body`, `test_card_recess_view`; Proben `tools/godot_shop_counter_probe.gd`, `tools/godot_secret_shop_probe.gd`.

## Paket-Hüllen (`CardPackView`)
- EIN Grundriß und EINE Dicke für jedes Paket. Stempel-Pakete tragen die Hülle ihrer Sorte aus Blender: Lochtasche (Zahlen), Kassettenfach (Material), Blister (Sonder); Seelen-Pakete sind eine Schale mit glühenden Kernen. `setup_pack(sort, dice, quality, front)` ist der Eingang.
- Im SICHTFENSTER steht die Form des vordersten Stempels (`print_layout`); er ist ab der Auslage gewürfelt und wird beim Öffnen Option 0. Drei Punkte darunter sind die drei Optionen.
- **Die Güte liest man von weitem**: Schärpe über der Kopf-Ecke und ein Schimmer als `material_overlay` über der ganzen Hülle (`pack_shimmer.gdshader`); Standard trägt nichts.
- **Modul-Pakete** (`setup_module_bag(grade)`) sind ein Stangenmagazin, die Stufe steht auf der Schärpe. Geöffnet zieht die rechte Kappe ab (`tear_open`; offen ist es sofort).
- Eine Hülle liegt immer (`lie_on_glass`, `arc_to`, `burst`, `dematerialize`); `lying_height` ist das Maß der Schächte. Der Modell-Cache ist der des ResourceLoaders: ein statischer hielte die Netze bis nach dem Beenden.
- **Module öffnen über der Wurfgrube**: `scene_root._start_module_bag_show` läßt das Paket dorthin fliegen und die Module in eine Reihe fallen (ein Tween, keine Physik). Topf-Module liegen ohne Beutel in derselben Reihe, ihre Körper kommen aus dem gewählten Haufen; bis der Einbau sie holt, liegen sie still und weichen Karten auf dem Grubenboden. `_sync_module_bag` ist der EINE Schreiber, `_sink_module_bag` zieht das leere Paket ein, hart räumt `_settle_module_bag_hard`; die Module bleiben dabei gebucht. Stempel- und Seelen-Pakete öffnen im Hub (`scripts/ui/CLAUDE.md`).
- Tests `test_card_pack_view`, `test_module_pack`; Probe `tools/godot_module_case_probe.gd`.

## Der Wurf (Einsatz)
- `scene_root._throw_bodies(entries, on_land, ...)` ist die EINE Wurf-Zeremonie: gestaffelte Parabeln mit Trudeln und Setzen. `on_land` kommt, wenn das LETZTE Stück liegt; mit `hand_over` gehören die Körper danach dem Aufrufer. `_settle_throws` räumt jeden Abbruch.
- Geworfen wird, was der Spieler zahlt, in echter Form: Chips je Stückelung (höchstens `THROW_SALVO_CAP`) aus ihrer Rinne, Energie als `ElkoBody`, ein geopferter Stempel als sein Riegel. Gebucht ist der Einsatz vorher.

## Der Wett-Tresen
Drei Plots rechts der Grube; Regeln und Lagen gehören `SideBetPanel` (ui/), `scene_root._bet_lies` fragt sie. Test `test_side_bet_counter`.
- **`BetChipBody`** ist die Wette als Chip: Zustandslicht, Stand auf Zähl-Beinchen (`set_state`), links das Einsatz-Modul mit Preisfenster (`set_stake`) und einem Kamm, in dem die geworfenen Chips hochkant stecken (`chip_transform`). Seine Mulde ist ein eigenes Loch (`PIT_BET_HOLDER0` + i), nur offen, solange der Körper steht.
- **`BetRewardBody`** ist das Preis-Tablett: Anzeige, Speicher, Wandler, Stecker (`money`, `energy`, `card`, `module`). Beim Kassieren wandert der Inhalt Einheit für Einheit in den Wandler (`discharge`; der leere Endzustand steht sofort). Andere Formen zeigen `BetCardStack` (Riegel nebeneinander oder gefächert), `BetPrizeView` (Chips, Elkos, Marke) und die Paket-Hülle.
- **`_write_bet_counter` ist der EINE Schreiber**: er vergleicht Bestand und Wunsch je Platz (`_bet_spec_key`) und fährt nur geänderte Plots. Der ORT gehört nicht in den Schlüssel, sonst würde die Auffahrt eines gewonnenen Preises ein Neubau.
- **Ablauf**: in der Auslage liegt der Gewinn oben; gesetzt wartet er PARKEND in seiner Grube unter dem Schirm, dessen stehende Zeile die Bedingung nennt; erfüllt fährt er auf. Das Loch ist genau die Fläche des Setzen-Knopfs (`_bet_plot_field`).
- Ist der Tresen nicht zu sehen oder fährt die Kamera, wird der Auftritt GANZ aufgespart (`_bet_pending_rise`) statt hart gesetzt, sonst fände die Nachholung nichts mehr zu fahren. Harte Wege: `_settle_bet_shafts`, `_park_bet_shaft`.
- Die Steuer je Hand ist Licht (`_fly_bet_tax`); am Einschlag leuchtet die Bedingung auf (`flash_cover_goal`).
- **Die Auszahlung**: gewonnene Ware steht auf EINER Plattform neben der Liste im Hub (`_raise_payout_batch`, Zellen meldet die Seite). Kassieren senkt alles ab (`_sink_payout_bodies`), dann fährt je Gewinnart ihr Licht (`_fly_payout_targets`). Pakete bleiben bis dahin zurückgehalten (`_withhold_payout_packs`), sonst stünde die Ware doppelt. Hart: `_settle_payout_shafts`.
- Tests `test_bet_chip_body`, `test_bet_reward_body`, `test_bet_card_stack`, `test_bet_prize_view`; Proben `tools/godot_bet_chip_probe.gd`, `tools/godot_bet_reward_game_probe.gd`.

## Charms: Projektoren und Disketten
- **`CharmRowView`**: zehn USB-Ports an der Rückwand, Projektoren belegen sie von der Mitte nach außen (`PORT_ORDER`). `set_projectors` und `set_charms` sind die EINEN Schreiber; `settle_hard` beendet jede Fahrt.
- **`CharmReaderView`** ist der Projektor: Linse, Hologramm, Front-Display (Zähler `set_badge`, Verkaufspreis `set_sale`), Auswurf-Taste. **`CharmDiskView`** ist die Diskette; gekauft kommt sie als `incoming` an und fliegt selbst in den Schlitz. Die Theke zeigt sie in einem `CharmProjectorView`.
- **Hologramm** (`apply_hologram`): je Modell-Fläche ein eigenes `ShaderMaterial` als Override, nie am GLB selbst. Die Modelle beleuchten eigene Strahler auf einer eigenen Lichtebene (`MODEL_LIGHT_LAYER`), sonst fräßen sie das Lichtbudget des Tisches.
- **Modelle laden im Hintergrund** (`request_model_scene` → `poll_model_scene`, höchstens `MAX_IN_FLIGHT`); `model_scene` blockiert. Kopflos wird nicht in Fäden geladen, der Renderer-Ersatz verträgt es nicht.
- **Gesten** (`scene_root._try_start_charm_reorder`): ziehen sortiert um, die Auswurf-Taste verkauft, ein Tipp führt hin. Verkauft springt die Diskette heraus, legt sich vor den Projektor, und eine Sektion zieht sie ein (`_eject_charm_disk`); das Geld reist als Licht. Ein gekaufter Projektor fliegt an seinen Port (`_fly_projector_home`) und erscheint in der Reihe erst bei der Landung.
- Ändert sich die Zahl der Projektoren, ziehen Adern, Klickzone und Kamera nach (`_on_projectors_changed`).
- Plan `docs/plan_charm_disketten.md`; Tests `test_charm_row_view`, `test_charm_reader_view`, `test_charm_projector_view`, `test_charm_disk_view`.

## Kombinations-Chips und Module
- **`ComboChipView`** steht auf der Zelle `ComboCellView`, die die einzige Quelle seiner Zahlen bleibt (`sync_cell`). Er trägt Name, Grundpunkte und Mult, nie eine Punktzahl. `set_option` merkt sich, ob die Kombination liegt oder gewählt ist; Farbe tragen nur Auswahl (`set_glow`), Rampenlicht (`set_spotlight`) und die ANSAGE-Plakette (`set_call(text, color)`: Leuchtrahmen um den ganzen Chip, Schild mit Wort und Faktor über den Fächern; `scene_root._sync_call_marks` schreibt sie je Bild, auch während die Hand läuft, Treffer grün, Fehlschuß rot).
- **`pin_offsets_px` ist die EINE Quelle der Pins**: daran dockt das Adernetz an. Die Zelle zentriert die Pin-SPITZEN, nicht das Gehäuse (`origin_offset`).
- **Modell-Fallen**: die Pins haben keine UVs und die des Gehäuses sind zerrissen, darum Triplanar; das Band braucht `BAND_SEAT_DROP`, sonst flimmert es; `combo_key` vor `setup` setzen.
- **Drei Fächer** rechts: ein Modul (`ComboPartBody`) ERSETZT sein Fach, leer steht das Blindfach. `set_sockets(parts, dimmed)` ist der EINE Schreiber (`scene_root._sync_combo_sockets`). Alle Module haben EINE Hülle (`HULL`) und ein Merkmal auf dem Deckel; die LED an der Schulter sagt die Seltenheit, die am Fuß die Art. Ihr Zustand geht über `set_state`.
- Fächer haben eigene Pick-Körper (`pick_of`); Einbau (`set_socket_beckon`), Umstecken (`set_socket_lifted`), Auslösen (`flash_socket`, Nachbar-Brücken über `play_bridge_pulse`).
- **Geld aus Würfeln zählt je Zug**: auf die einzelnen Auslösungen verteilt es `ScoreBreakdown.attach_activation_money` nur zur ANZEIGE.
- Modelle `tools/blender_pin_models.py`; Tests `test_combo_chip_view`, `test_combo_sockets`, `test_combo_part_models`, `test_combos_scene`; Probe `tools/godot_combo_bay_probe.gd`.

## Der Topf (`PotFloorBody`)
- Im Schacht liegt ein Graphit-Rahmen ohne Zierring (`rail_mesh`, vom ovalen Rand der Mulde bis an den eckigen Schacht; `setup(half, skin, frame)`), eine Haaresbreite UNTER dem GLAS (`sunk_floor_skin` mit `display_glass_holes`). Das Glas spannt den GANZEN eckigen Schacht und ist ein Bildschirm bis an die Fassung: es deckt nur Helles, darum liegt in der Anzeige ein dunkler Grund unter dem Schacht (`TableScreen.set_pit_backing`), und Karten auf dem Grubenboden (Boss-Angebot, Wahl nach dem Boss) nehmen `scene_root._pit_screen_rect()`; solange eine oder die Haufen liegen (`_pit_screen_covered`), sind Zählleiste, Hand-Zähler und Tasten fort. Rand und KRAFTFELD sind bündig; das Feld (`_build_field`, dasselbe leuchtende Glas wie der Schirm der Wett-Gruben, `LiftShaftView.COVER_…`; beim Nehmen fort) liegt zwischen Rahmen und Glas über dem GANZEN Schacht. Darunter ist die Grube ein ovaler Filzschacht (`bowl_mesh`, Höhe rein aus `floor_y`/`height_at`): steile Wand mit `FLUTES` Riefen, runde Kehle, unten ein großer flacher BODEN (`FLAT_RHO`, leer `BOWL_DEPTH` tief) mit dem ABFLUSS in der Mitte. Der Boden ist eine eigene Scheibe (`_build_floor`) und sinkt im Schacht, wenn der Haufen höher als `PILE_ROOM` steht (`depth_for`, höchstens `SINK_MAX`). In der oberen Wand sitzt der EINLAUF (`_build_inlet`, `inlet_point`) in einer von drei Formen (`inlet_style`, `set_inlet_style`: Schlitz, Düse, Lichtnaht, aus der die Gems wachsen); `inlet_launch` sagt je Form, wo ein Gem erscheint und wohin er rollt. Probe `tools/godot_einlauf_probe.gd`.
- **Gems: Körper nur im Fall, danach gebacken** (`plan_gems.md`): jedes Gem hat Stückelung, Schliff (`CUT_BRILLIANT`/`CUT_QUARTZ`/`CUT_ROSE`, je Gem zufällig aus `gem_look(key)`, je eigener Shader) und Größe (`SIZE_LENGTH` je Größenklasse ± `SIZE_JITTER`). Höchstens `ACTIVE_CAP` echte `RigidBody3D` zugleich (`physical`, Jolt, eigene Ebene `PHYS_LAYER`, Hülle `cut_shape`); eine große Einzahlung rollt nur `DROP_STREAM_MAX` Stücke (die größten zuerst), der Rest wächst an seinem Platz auf dem Haufen (`POP_MAX` sichtbar animiert). Gelandete Gems verlieren ihren Körper und werden in EIN MultiMesh je Schliff GEBACKEN (Farbe und Schimmer in Instanz-Farbe und Custom-Data), darunter ein `HeightMapShape3D` „Haufen“ auf dem sinkenden Boden (Zellen `CELL`, gedrosselt neu geschrieben, `FIELD_INTERVAL`); ein liegender Haufen kostet kein Bild CPU. Gebackenes hängt am Boden (sinkt mit), Bewegtes am Körper. Die Lage ist eine reine Funktion (`layout`: Stapeln über ein Höhenfeld, Mitte bevorzugt, `CENTER_PULL`); `settle_hard` backt sie, mit `physical = false` (Tests) fährt jedes Gem an seinen Platz. Ab `OVERFULL` Stücken dunkelt der Schleier (`VEIL_FULL`). Farbe `gem_tint` aus `PotReadoutView.tint`, unter der Bloom-Schwelle.
- `scene_root._sync_pot` seat'et je Bild `_pot_shown`, den Stand bis zur nächsten Zeremonie: Einzahlen fällt erst, wenn keine Würfel mehr liegen (`_play_pot_deposits` → `drop(receipt)`: je Beleg fällt, was `added` brachte, gestaffelt aus dem Einlauf; was niemand einzahlt, rollt nach `PENDING_HOLD` von selbst); ein Fumble zieht die verlorenen Gems durch den Abfluss ab (`_play_pot_fumble` → `drain(pot_lost)`: höchstens `MOVE_MAX` rutschen sichtbar zur Mitte, der Rest verschwindet, der Haufen wird neu gebacken); NEHMEN öffnet das Glas, ALLE Gems steigen aus dem Schacht und laufen über der Mitte zusammen (`merge()`, Punkt `merge_world()`, Signal `merged`); dort übernimmt das Licht (`PotBlobBody`), der gebuchte Rest liegt danach wieder am Boden; der gestiegene Faktor pulst weiß (`pulse`). Gedimmt, solange Würfel liegen; gedeckt unter Boss-Karte und Wahl. Harter Weg `_pot_hard`.
- Das NEHMEN hält das Rundenende nach einem Boss-Sieg vor dem Kassieren (`_pot_payout_hold`, solange `pot_payout_pending`): Kamera zur Grube, die Einzahlung des Bosses fällt, die Gems verschmelzen zum Licht, das sich in drei FELDER teilt (`_pot_field_rects_px`: Drittel des Spielfelds, links Kasse, Mitte Ware, rechts Hauptgewinn). Dort wachsen die HAUFEN (`PotHeapsBody`), darunter steht die Spalten-Seite im Hub (`PotBundleView`, ui/), die Kamera rahmt beides temporär (`_frame_pot_choice`). Erst die Wahl bucht (`_book_pot_choice` → `take_pot(index)`): die übrigen Haufen fallen durch das geöffnete Glas zum Abfluß (`fall`, `PotFloorBody.open_glass`, `drain_world`), vom gewählten reisen Geld und Energie als Licht, Stempel und Seelen fliegen von ihrem Riegel ins Lager, die Module übernimmt die Grube-Reihe als Körper (`take_parts` → `_keep_pot_parts`). Ein Klick vor der Wahl springt zur stehenden Wahl; mit nur einem Bündel zerfällt das Licht von selbst. Harter Weg der Zeremonie `_pot_ceremony_hard` (räumt Haufen und Seite, `_close_pot_heaps`). Nach normalen Runden pulst nur der Faktor (`raise_pot` + `_play_pot_raise`).
- **Die Haufen** (`PotHeapsBody`): je Stück ein echter Körper (Riegel, Modul, Chip-Stapel aus `ChipStackView`, violette Energie-Zellen), gelegt von `layout` (rein: Reihen im Feld, was nicht paßt, legt sich als Lage versetzt darüber, mittig). `seat({bundles, fields, half, hover}, hard)` ist der EINE Schreiber (je Bild aus `_sync_pot`, das überfahrene Feld hebt sich), `grow`, `fall`, `take`, `settle_hard`, `clear`. Test `test_pot_heaps_body`.
- **Die Zählleiste** (`PotCounterBody`) ist eine Messingplatte, flach auf dem Kopf des Rahmens, mit genau zwei Werten: das Fenster des FAKTORS und ein Brillant-Gem mit dem sechsstelligen Rollenzählwerk (`DRUMS`) des WERTS aller Gems; die Stückelungen zählt sie nicht einzeln. Links neben ihr steht auf dem Rahmen der Hand-Zähler (`set_hand`, aus `scene_root._sync_pit_decision`). `seat(state, hard)` ist der EINE Schreiber (je Bild aus `_sync_pot` mit dem Stand unter dem Glas), nur gewechselte Rollen drehen; `readings` rechnet rein. Auf dem Glas steht vom Topf nichts mehr.
- **Die Tasten** (`PitKeyBody`): NEHMEN links und WÜRFELN rechts stehen als lange Sechsecke auf den unteren Ecken des Rahmens, nur so groß wie ihr Wort, und tragen NUR dieses Wort (Punkte, Würfelzahl und Topf-Warnung nennen sie nicht). Die Knöpfe der Anzeige führen weiter Zustand und Farbe, sind aber unsichtbar (`TableScreen.pit_keys_physical`); `scene_root._sync_pit_keys` spiegelt sie je Bild auf die Tasten (`seat`), `_try_pit_key_click` löst VOR der Maus-Weiterleitung das Signal des Knopfs aus. Test `test_pit_key_body`. Unter dem Zielbalken liegt das Band von `NextWareView` (gezahlte Balken, „noch N“; `place_score_screen`).
- **Das Licht** (`PotBlobBody`): eine pulsende Kugel über der Grube, Größe nach Wert (`radius_for`, gedeckelt), umkreist von Funken in den Farben der Gems im Haufen (`spark_counts`: weiß fest, sonst Wurzel der Stückzahl je Farbe, gedeckelt). `seat(state, hard)` ist der EINE Schreiber mit den Lagen `off`, `glow`, `split` (je Bündel ein Licht in sein Feld, `targets`) und `burst` (Zerfall an `at`). Sein Kern blitzt mit Absicht über die Bloom-Schwelle.
- Tests `test_pot_floor_body`, `test_pot_blob_body`, `test_pot_counter_body`, `test_pot_readout_view`; Probe der Zeremonie `tools/godot_pot_bundle_probe.gd`; Proben `tools/godot_pot_probe.gd`, `tools/godot_grube_filz_probe.gd`.

## Das Expansion-Feld (`ExpansionFieldBody`)
- Zwei Plätze (`PLACES` = `ExpansionRig.MAX_OWNED`), je einer links und rechts der Wertung, knapp über ihrer Mitte (`flank(lo_z, hi_z, mid_x)`, Abstand `FLANK_GAP` jenseits der Blende, `FLANK_LIFT`; `TableScreen.expansion_rects`, zwei Deck-Möbel „EXPANSION“). Je Platz ein dunkles Bett mit Boss-Siegel bzw. eine WABE (`ExpansionBody`) mit fünf Patch-Steckplätzen; Schild und Zähler stehen außen, zur Wertung hin bündig. `seat(run.expansion_field_state(), hard)` ist der EINE Schreiber (`scene_root._sync_expansion_field`), Zeichen aus `Patch.glyph_lines`/`rarity_color` (`set_sources`). Bedient wird von der Grube aus (Klickzone über beide `place_footprint`); der Zeiger über Maschine oder Kachel legt das Datenblatt auf den Grubenboden (`ExpansionSheetView`, ui/). Wertungs-Licht einer Expansion fährt in einem Knick in die Wertung (`score_route`, Quelle `expansion`).
- **EINE Größe**: `PatchTileBody.SIZE` (= `ExpansionBody.SIZE`) skaliert jedes Maß von Kachel, Wabe und Deckel, das Modell trägt sie als `scale`; Feld, Wahl nach dem Boss, Flug und Patch-Feld der Theke lesen daraus.
- **`PatchTileBody`** ist die Kachel, überall derselbe Körper und EIN Netz: an der Wabe, im Patch-Feld der Theke, als Patch- oder Firmware-Angebot in der Grube. Eine gekaufte fliegt im Trage-Bogen ans Feld (`_fly_patch_tile`); ist die Expansion voll, fragt `_pick_patch_slot` modal, welche weicht (die Frage steht als Kopf des Datenblatts in der Grube).
- Die WAHL nach dem Boss: die Körper steigen gestaffelt durchs gedeckte Glas der Grube (`_open_rig_choice`; Maschinen nur als Sockel, `ExpansionBody.core_only` verwirft die Betten im Shader, Maß `core_bounds`), der gewählte fliegt ans Feld (`_fly_rig_choice`), die übrigen sinken; gelandet steht die Wabe des Felds mit ihren Plätzen. Hart räumt `_rig_choice_hard`.
- Zeremonien der Regeln blitzen die Maschine (`_rig_flash`) und starten dort ihr Licht: Zähl-Schritte (`_play_rig_step`, `_play_rig_final`), Erlaß und Umbuchung zu Rundenbeginn (`_play_rig_round_begin`, Energie als Meteore in die Akku-Bank), das Leeren des Topfs durch das Live-System (`_play_leg_pot_clear`).
- Tests `test_expansion_field_body`, `test_expansions_at_table`; Probe `tools/godot_expansion_probe.gd`, Spielprobe `tools/godot_expansion_run_probe.gd`.

## Das Chip-Tray (`ChipTrayView`, `ChipTrayDress`)
- Die Börse als Körper: geneigte Rinnen, je Stückelung eine, die Chips stehen hochkant. Die Belegung ist eine REINE Funktion des Geldes (`belegung`: von unten gefüllt, getauscht erst, wenn eine Rinne voll ist). Es gibt keinen eigenen Kontostand.
- Jede Änderung ist ein gerechneter Übergang (`transition`: Einlauf, Abgang, Übertrag, Borgen), den `play` abspielt; die neue Belegung steht sofort. Alles kommt LINKS herein, alles geht RECHTS durch die Sperre. `seat_hard` ist der harte Schreiber. Ein erwarteter Einlauf wartet auf seinen Kometen (`land`).
- `ChipTrayDress` ist die Fassung (Lichtkanäle, Wert-Kappen, Füllmarken, Sperren), `TreasureChestView` malt nichts und meldet Punkte für Grube und Kometen. `ChipStackView` baut Chips für Gewinne und Würfe.
- Tests `test_chip_tray`, `test_chip_tray_view`, `test_chip_tray_dress`, `test_chip_stack`; Probe `tools/godot_chip_dress_probe.gd`.

## Die Akku-Bank (`EnergyBankView`)
- Ein Batterie-Rack in einem versenkten Schacht rechts neben dem Chip-Tray (`scene_root._setup_energy_bank`, Loch `PIT_ENERGY` aus `shaft_world_corners`). Je Platz ein Einschub mit fünf Fenstern, ein Fenster je Energie; leere Plätze sind offene Fächer.
- `set_energy(energy, cap)` ist der einzige Eingang. Wächst die Obergrenze, fliegt der neue Einschub von der Theke herüber (`fly_in`); er steckt dabei schon.
- Test `test_energy_bank_view`, Probe `tools/godot_energy_style_probe.gd`.

## Die Jukebox (`JukeboxView`, `JukeboxChanger`)
- Sie IST die Ecke der Wanne: eine Trommel mit einer Platte je Song, davor der gebogene Cover-Schirm (`JukeboxScreenView`, ui/). Das Gehäuse kommt aus Blender (`tools/blender_jukebox_export.py`), Platten, Schirm und Pult sind im Code gebaut.
- `scene_root._sync_jukebox` reicht ihr je Bild den Stand des `MusicDirector`. `pick` sagt, was der Zeiger trifft: die Lampe schaltet einen Song an oder aus, das Cover spielt ihn, ein Zug tauscht zwei Plätze der Reihenfolge, die Tasten blättern. Das geht überall, wo sie zu sehen ist; Auswahl und Reihenfolge merkt sich `GameSettings` als Dateinamen, damit neue Songs nichts verschieben.
- **Der Wechsler bestimmt den Einsatz**: ein neuer Song klingt erst, wenn die Nadel liegt (`needle_down` → `MusicDirector.start_cued`, dafür `deferred`). `settle` stellt den Endzustand ohne Fahrt. Die Kippachse läuft durch den Griff an der Vorderkante; der Tonarm schwenkt ganz aus dem Plattenkreis, bevor die Platte steigt.
- Test `test_jukebox_view`; Proben `tools/godot_jukebox_probe.gd`, `tools/godot_jukebox_change_probe.gd`, `tools/godot_jukebox_screen_probe.gd`.

## Musik und Klang
Busse in `default_bus_layout.tres`: Music (duckt per Sidechain unter Score), SFX, darunter Dice, Score und UI.
- **`MusicDirector`**: liegen Songs in `assets/music/tracks/`, spielt er sie der Reihe nach, und die Phase ändert nur den Pegel (`TRACK_MIX`). Sonst laufen vier Schichten (`MIX`), fehlende Dateien werden synthetisiert. Vorgaben für Dateien stehen in `assets/music/LIESMICH.md`.
- Schichten müssen gleich lang sein und im SELBEN Bild starten, nur so bleiben sie synchron; geblendet wird erst auf der nächsten Taktgrenze. MP3 ist nur für ganze Songs erlaubt: der Encoder hängt Stille an, in einer Schleife hört man sie.
- `scene_root._sync_music` fragt die Phase je Bild, `set_mood` ist idempotent.
- **`SfxBank`**: `play(name)` für alles außer der Wertung; ein unbekannter Name bleibt still. Platzhalter sind synthetisiert, eine gleichnamige Datei in ihrem `SFX_DIR` ersetzt sie. Knöpfe klingen von selbst (sie hängt sich an jeden neuen; Meta `sfx_silent` nimmt einen aus), Geld je Chip mit `play_money`.
- **`ScoreAudio`** hängt an den Wertungs-Signalen der Anzeige: je Schritt eine Stufe höher auf `LADDER` (G-Moll-Pentatonik, dieselbe Tonart wie die Musik); `begin_hand` setzt zurück, `begin_climb`/`on_climb` begleiten den Balken.
- Tests `test_music_director`, `test_sfx_bank`.

## Gemeinsame Bausteine
- `StationParts`: gebürsteter Stahl mit festem Schlüssellicht (`steel`), Eigenlicht unter der Bloom-Schwelle (`lit`), viele Quader als EIN MultiMesh (`swarm`), flache Schrift (`label`). `TableProps`: schattenloser Quader (`box`), leuchtendes Metall, Reihen-Plätze, nächstes Stück unter dem Zeiger.
- `DrumView.lacquer()` ist der Klavierlack aller Bauteile.
- `PackPitView` ist eine stehende Grube mit Auskleidung, `CardRecessView` die Mulde einer Theken-Wanne. Die Paneele der Wände messen sich an der LÄNGSTEN Kante, sonst bekommt eine flache Grube ein dichtes Streifenmuster.
- `ChipFrameView` baut Rahmen als Ring längs eines gerundeten Rechtecks (`ring_mesh`, `collar`) und liefert den Stahl-Shader der Stationen.
- `ScoreShockwave` ist ein Stoßwellen-Ring in der Anzeige, der sich selbst wegräumt.
- `HubView` (`hub_view.gd`) liegt in diesem Ordner, ist aber ein 2D-Fenster; seine Regeln stehen in `scripts/ui/CLAUDE.md`.
