# Inventar: was an der alten Werkstatt hängt (Karten als Stempel, Welle 1)

Arbeitsgrundlage für die Umbau-Agenten der Wellen 2–4 von `docs/plan_karten_stempel.md`.
Stand: Code am 2026-12-09 (master `4bdc9e5` plus der laufende Regel-Kern-Agent in
data/, core/, test/unit). Alle Zeilennummern gelten für diesen Stand und verrutschen
mit jeder Änderung — vor dem Schneiden neu greppen.

Schicksal: **STIRBT** = fällt ersatzlos, **BLEIBT** = unverändert, **UMBAU** = bleibt
als Ort/Name, ändert Inhalt oder Signatur, **VERLEGEN** = der Code wird anderswo
gebraucht und muss umziehen, bevor seine Datei stirbt.

Kurzfassung des Zielbilds (Plan Abschnitt 6): rechts am Vorrat die PRÄGEBANK (sechs
Netze des gewählten Blocks, 3 × 2, so hoch wie der Vorrat), darunter EIN Streifen mit
der Walze zu DREI Scheiben (je Scheibe ein Schalter GENAU/BLIND), der Ziffern-Matrix
(`BlockSummaryView`) und PRÄGEN samt Umschalter „+“, darunter das unveränderte Magazin.
Es sterben: Vorschau, Info-Schirm, Podest samt Kammer/Brücke/Gerüst, UPGRADES-Chip,
Speicher-Bank, Scheiben-Kauf/Hauben, die Übertragung (Strom über die Walze) und die
Serie (`SeriesResolver`/`apply_series`), dazu der Block-Tausch der Block-Ansicht.

---

## 1 · `scripts/ui/workshop_view.gd` (2897 Zeilen)

### 1.1 Kopf und Signale (Z. 1–65)

| Z. | Bezeichner | Schicksal | Bemerkung |
|---|---|---|---|
| 1–22 | Klassen-Kommentar | UMBAU | beschreibt Layout E |
| 24 | `signal die_chosen(die)` | UMBAU | wird Wahl des BLOCKS (Reihe) bzw. Würfels der Bank; Empfänger `scene_root._on_workshop_die_chosen` (3267) |
| 26 | `signal target_changed(die)` | STIRBT | Ziel der Serie; Empfänger `_on_workshop_target_changed` (3276) |
| 30 | `signal series_applied(result, from_px)` | UMBAU | wird „Prägung gebucht“ mit `press_cards`-Ergebnis (`steps`); Empfänger `_on_series_applied` (2801) |
| 33 | `signal die_stages_changed` | UMBAU | Neuaufbau meldet Bank-Layout; Empfänger `_on_die_stages_changed` (3260) |
| 36 | `signal pack_landed(uid)` | BLEIBT | Magazin-Lieferung |
| 39 | `signal pack_unslotted(slot_index, uid)` | BLEIBT | Karte von Scheibe zurück ins Magazin |
| 42 | `signal press_started` | UMBAU | vor der Buchung (Zellen noch auf den Scheiben) |
| 46/48 | `chamber_opening(time)`, `chamber_closing(time)` | STIRBT | Kammer |
| 50 | `slices_locked(time)` | STIRBT | Verriegeln der Übertragung |
| 54/57 | `stream_passed(...)`, `stream_struck(time)` | STIRBT | Strom; die blinde Zeremonie bekommt eigene Meldungen |
| 60/63 | `shelf_scrolling`, `shelf_scroll_snapped` | BLEIBT | Magazin |
| 65 | `result_toggled(on)` | BLEIBT | Umschalter ORIGINAL/ERGEBNIS, jetzt für die Bank |

### 1.2 Konstanten (Z. 67–171, dazu 1364–1384)

- BLEIBT (auch außen gelesen): `TEXT_COLOR` 67, `MUTED_COLOR` 68 (WorkshopInfoView, scene_root), `GOLD` 69 (scene_root `_pool_feeder_palette` 5640), `OPERATOR_TINT` 72, `CARD_ASPECT` 104, `SLICE_NUMBER_UNITS`/`SLICE_NUMBER_GAP` 106–107, `ACTION_WIDTH/HEIGHT/SPAN_SHARE` 131–133, `ACTION_FONT_SHARE`, `ACTION_TEXT_PAD`, `ACTION_WIDEST` 140–142, `SPENT_TEXT`, `BANNED_TEXT`, `SPENT_COLOR` 144–146, `U_PER_FACE` 88, `STREET_GAP` 91 (scene_root `_fach_spot_px`), `FACH_UNITS` 139 (UMBAU, Schale zieht um).
- STIRBT: `SUM_OWNER`/`ORIGINAL_OWNER`/`RESULT_OWNER`/`PREVIEW_OWNER` 74–77 (`SUM_OWNER` auch in scene_root 11775), `STAGE_FACES`, `STAGE_HEIGHT` 83–84, `PODIUM_TILT_TRIM` 95, `PODIUM_HEAD_FACES` 98, `CHAMBER_FACES` 100, `LOCKED_COLOR` 109 (scene_root 11826), `TRACE_*` 111–117, `FEED_PITCH`, `FEED_WIDTH` 119–120, `STORAGE_*` 122–126, `CHIP_LEG_UNITS` 135, `INFO_GAP_SHARE` 137, `CHAMBER_OPEN_TIME`, `CHAMBER_CLOSE_TIME` 153–154, `DRAIN_TIME` 157, `LOCK_TIME`, `LOCK_STAGGER` 159–160, `STREAM_STEP`, `STREAM_RAMP`, `STREAM_OPERATOR_EXTRA` 163–165, `STRIKE_TIME`, `STRIKE_HOLD` 167–168, `FALLBACK_SLOTS` 171, `PODIUM_RIM`, `PODIUM_NET_PAD`, `PODIUM_FACE_GAIN` 1373–1379, `ENTRY_BUS_UNITS` 1384.
- UMBAU: `DRUM_SLICES` 1365 (6 → 3, = `GameRun.PRESS_SLICES`; gelesen in scene_root 3708, 3727, 3773, 11819, 11821), `EQ_SIGN_UNITS` 1381 (Umschalter-Feld im neuen Streifen).
- BLEIBT (außen gelesen): `DRUM_AIR` 1367, `DRUM_SIDE_AIR` 1369 (DrumView 562/563/637/638/676/689/779/780, ShelfStackView 911), `DRUM_SHELF_GAP` 1371.

### 1.3 Zustand und Aufbau (Z. 173–470)

| Z. | Bezeichner | Schicksal |
|---|---|---|
| 173–194 | `var run` (Setter verbindet `packs_changed`, `pool_changed`, `press_changed`, `energy_changed`) | UMBAU: `energy_changed` → `_on_energy_changed` nur für den Scheiben-Kauf → fällt; `_drop_series()` wird `_drop_plan()` |
| 196–216 | `_content`, `_net`, `_net_host`, `_podium_stage_host`, `_podium_view_host`, `_podium_net`, `_preview_host`, `_preview_net`, `_preview_key`, `_die_view_key`, `_burn_struck` | STIRBT (an ihre Stelle die sechs Bank-Netze) |
| 219 | `result_shown` | BLEIBT (Umschalter) |
| 229 | `hover_die` | STIRBT (Vorschau), Bank zeigt Block |
| 237, 239 | `_slot_buttons`, `_unlock_button` | UMBAU / STIRBT |
| 241–259 | `_drawer`, `drum_frame`, `_shelf_scroll`, `_drag_column`, `_last_drag_px`, `_pending_arrivals`, `_queued_pops` | BLEIBT |
| 263–289 | `editing_locked`, `data_cell_px`, `unit_px`, `die_face_px` | BLEIBT |
| 298–314 | `_series`, `_series_slots`, `_chosen_index`, `_announced_target`, `_hover_slot`, `_hover_pack_uid`, `_drag_from` | UMBAU: `_series*` wird der PLAN je Scheibe (`{uid, mode, die, face, cell, turns}`), `_chosen_index` → gewählte Reihe, `_announced_target` STIRBT |
| 320–326 | `_burning`, `_burn_step`, `_burn_gen`, `_burn_die`, `_burn_terms`, `_burn_result`, `_burn_anchor` | STIRBT (Zeremonie) |
| 332–346 | `_result_die`, `_result_projection`, `_action_button`, `_sum_host`, `_sum_net_view`, `_sum_signature`, `_sum_mode`, `_sum_projection`, `_sum_cell` | STIRBT (außer `_action_button` BLEIBT) |
| 348–366 | `_ready`, `_process` | UMBAU |
| 368–384 | `static text_block_lines`, `text_block_height` | BLEIBT — `ShopController` 601 liest `text_block_lines` |
| 386–436 | `refresh`, `_refresh_content` | UMBAU (baut Bank statt Gleichung) |
| 438–458 | `_ensure_sum_net`, `_sync_sum_net_park` | STIRBT |
| 460 | `_free_own` | BLEIBT |

### 1.4 Layout-Getter (Z. 472–610)

| Z. | Methode | Schicksal | Aufrufer außen |
|---|---|---|---|
| 472 | `drum()` | BLEIBT | intern |
| 491 | `_global(rect)` | BLEIBT (privat, aber von scene_root 8719, 8722, 11822 gerufen) |
| 496 | `slice_rect(i)` | BLEIBT (3 Scheiben) | scene_root 3709, 3728, 3729, 11822 |
| 501/505 | `drum_pit_rect`, `drum_pit_radius` | BLEIBT | 3829, 3832, 4086, 4769 |
| 510/514 | `drum_side`, `drum_pitch` | BLEIBT | 3711, 3712, 3847 |
| 521 | `upgrades_net_rect` | STIRBT | 8719 |
| 525/529 | `preview_net_rect`, `preview_rect_px` | STIRBT | 8733 |
| 533 | `info_rect_px` | STIRBT | – |
| 538 | `stage_px` | STIRBT | – |
| 544–566 | `podium_stage_rect`, `podium_rect_px`, `podium_plate_px`, `podium_net_rect`, `podium_stage_center` | STIRBT | 3366, 3381, 3382, 8722, 8729 |
| 569/573 | `chamber_rect`, `chamber_rect_px` | STIRBT | 3882, 3964, 3998, 8706, 8721 |
| 577 | `sign_rects_px` | UMBAU (Umschalter im Streifen) | 8712, 11785 |
| 584 | `stamp_seat_px` | UMBAU (PRÄGEN im Streifen) | 8725, 11791 |
| 589 | `equation_area_px` | UMBAU → Bank ∪ Streifen | – |
| 594 | `hit_rects()` | UMBAU (Walze, Trays, Bank, Matrix, PRÄGEN, Umschalter) | 1303, 11339 |
| 607 | `stamp_seat_rect` | UMBAU | intern |

### 1.5 Straße, Umschalter, Busse (Z. 610–1070)

| Z. | Bezeichner | Schicksal |
|---|---|---|
| 610 | `_build_street` | UMBAU (Bank + Streifen) |
| 621, 638 | `_build_toggle`, `toggle_result` | BLEIBT (Ort neu) |
| 645 | `_build_traces` | STIRBT |
| 662, 679 | `bus_paths_px`, `bus_tints` | STIRBT (scene_root 8717, 8724) |
| 687 | `static lane_tint` | STIRBT (prüfen, ob DieViewDress-Ersatz sie braucht) |
| 692, 704 | `_slice_tints`, `_slice_lanes` | UMBAU (`_slice_tints` evtl. für Scheiben-Schalter) |
| 716–743 | `static entry_y`, `entry_paths`, `feed_paths`, `feed_x` | STIRBT |
| 748–942 | `class TraceLayer` (gemalte Bahnen) | STIRBT |
| 944–1070 | `class StorageBody` (Speicher-Platine, `ROW_CELLS`) | STIRBT — `DieViewDress` 211 liest `WorkshopView.StorageBody.ROW_CELLS` |

### 1.6 Podest, Vorschau, Die-View, Speicher (Z. 1071–1360)

| Z. | Methode | Schicksal |
|---|---|---|
| 1073, 1084 | `_podium_host`, `_net_screen` | STIRBT (`_net_screen` evtl. Vorlage für Bank-Netz-Schirme) |
| 1103 | `_build_podium` | STIRBT |
| 1127–1197 | `_build_preview`, `preview_projection`, `preview_mode`, `_fill_preview`, `preview_holes_px` (scene_root 8733), `preview_die`, `shown_die` | STIRBT |
| 1203, 1209 | `die_view_mode`, `die_view_label` (scene_root 11787) | UMBAU → Modus der Bank ORIGINAL/ERGEBNIS |
| 1213–1252 | `_net_in_view`, `_view_source_changed`, `_fill_podium`, `_sync_net_shown` | STIRBT |
| 1261 | `podium_cell()` | VERLEGEN/UMBAU — **scene_root 1199 `_place_pit_net_field` misst daran die Zelle des Gruben-Netzes**, 8726 DieViewDress |
| 1269 | `_build_equation` | STIRBT |
| 1280–1308 | `storage_cells_px`, `storage_chips_px`, `storage_tints`, `_build_storage` | STIRBT (scene_root 8675–8677, 8705, 8720) |
| 1327 | `before_die` | UMBAU (ORIGINAL der Bank = Block vor der Prägung) |
| 1335 | `static empty_net_cross(cell)` | VERLEGEN — `PackChoiceView` 757, 763 |
| 1355, 1359 | `net_cell`, `net_span` | UMBAU (Bank-Zelle) |

### 1.7 Die Layout-Kette `drum_layout` (Z. 1362–1530) — UMBAU

- BLEIBT: `static drum_side_px(card)` 1387, `slice_length_px(card)` 1391.
- STIRBT: `chamber_side_px` 1395, `podium_anchor_drop` 1400, `podium_plate_size` 1406, `podium_gain` 1413, `podium_net_size` 1422.
- `static drum_layout(pool, card, die_face, u, pit_floor := 0.0)` 1437: Rückgabe heute
  `{pit, slices, chamber, stamp, shelf, columns, trays, info, original, upgrades, signs,
  preview, equation, podium, podium_stage, podium_net, bounds}`. Neu: `pit` (3 Scheiben,
  Graben = 3 × Teilung), `slices`, `stamp`, `signs`, `shelf`, `columns`, `trays`,
  `bounds`, dazu `bank` (rechts am Pool, oben bündig, Höhe = Pool), `bank_nets` (3 × 2),
  `matrix`, `switches` (je Scheibe der Schalter). Sterben: `chamber`, `info`, `original`,
  `upgrades`, `preview`, `podium`, `podium_stage`, `podium_net`; `equation` wird `bank`
  ∪ Streifen (scene_root liest `equation` in 1264, 1315 und für das Deck 1225).
- Leser in scene_root: `_place_workshop_strip` 1263 (einziger Aufrufer im Spiel); Tests
  `test_workshop_drum_layout`, `test_workshop_fixed_layout`; Proben siehe 6.

### 1.8 Zielwürfel / Wahl (Z. 1531–1690) — UMBAU zu Block-Wahl

| Z. | Methode | Schicksal | Aufrufer |
|---|---|---|---|
| 1534 | `pool_defs` | BLEIBT | |
| 1540, 1546 | `chosen_die`, `chosen_index` | UMBAU → gewählte Reihe / Würfel des Plans | scene_root 3309, 5365, 11756, 10539, 10570 |
| 1551, 1557, 1562 | `target_die`, `podium_die`, `seated_die` | STIRBT | 3303 |
| 1568, 1579, 1589 | `choose_die`, `clear_choice`, `choose_index` | UMBAU (`choose_row`/Block) | 3284, 3311, 10573, 10575 |
| 1593 | `_announce_target` | STIRBT | |
| 1601–1655 | `preview_target`, `showing_result`, `_drop_result`, `preview` (ruft `run.resolve_series` 1629), `_full_projection`, `_highlight_faces` | STIRBT → ersetzt durch `run.press_preview(plan, row)` |
| 1657, 1662 | `target_net_center`, `ist_net_center` | STIRBT | |
| 1669, 1674 | `bench_open`, `bench_rect` | UMBAU (`bench_rect` = Werkbank-Fläche, scene_root 1284; `bench_open` 3456, 3461 stirbt mit dem Podest) |
| 1679, 1684 | `static unit_for`, `unit` | BLEIBT | |

### 1.9 Scheiben (Z. 1690–1999) — UMBAU (3 Scheiben, Plan je Scheibe)

| Z. | Methode | Schicksal | Aufrufer außen |
|---|---|---|---|
| 1693 | `slot_count` (liest `run.series_slots()` 1694) | UMBAU → fest 3 | 3691, 11818 |
| 1700, 1709 | `slot_card`, `slice_uids` | BLEIBT (Inhalt Plan) | 3774, 7808 |
| 1720 | `_first_free_slot` | BLEIBT | |
| 1729 | `lie_span_px` | BLEIBT | |
| 1734, 1744 | `_build_slices`, `slice_number_band_px` | BLEIBT / UMBAU (Schalter unter den Scheiben) | 3713 |
| 1754–1789 | `_build_unlock`, `_on_unlock_pressed` (`run.buy_drum_slot` 1777), `_on_energy_changed`, `_sync_unlock` | STIRBT (Scheiben-Kauf) |
| 1791, 1806 | `_slice_button`, `_arm_slot` | UMBAU (Klick = zurück, Zug = umsortieren, Schalter GENAU/BLIND neu) |
| 1816–1831 | `press_slot_sorts`, `press_slot_uids` (scene_root 7692, 11757), `press_slot_anchors` | UMBAU |
| 1838 | `shelf_locked` | BLEIBT (Bedingung „Zeremonie läuft“ umbauen) | 7748, 7863, 9817 |
| 1843–1897 | `slot_pack`, `_seat_series`, `_clear_series`, `slot_pack_from_stack`, `clear_press_slot`, `move_slot` | UMBAU (Karte legt sich auf nächste Scheibe und führt den GEIST) |
| 1917, 1931 | `_on_slot_input`, `slot_at` | BLEIBT | 11682, 11777 |
| 1941, 1956 | `_slot_cards`, `static card_data` | UMBAU (`card_data` liefert heute `net`, `glyph` aus `stamp_net` 1958–1959 → Stempel + Ladungen) |
| 1965, 1977, 1986 | `slotted_packs`, `stamping_card_count`, `_prune_series` | UMBAU |

### 1.10 PRÄGEN-Sitz (Z. 1999–2116) — UMBAU

`_build_action_seat` 1999, `stamp_label` 2020 (scene_root 11793), `_seat_button` 2025,
`press_spent` 2039 (`run.series_press_allowed`, `run.press_banned`; scene_root 8728,
11757), `_spent_button` 2042, `can_pull` 2056 (scene_root 8728), `_seat_fit` 2067,
`action_size` 2075, `action_font_size` 2080, `stamp_blocker` 2096 (scene_root 11758,
11792): Sitz und Rot-Anzeige BLEIBEN; die Bedingungen lesen künftig
`run.press_plan_error(plan, row)` statt Ziel/Serie.

### 1.11 UPGRADES-Summe (Z. 2117–2184) — STIRBT

`_sum_view_source`, `_sum_nets`, `_sum_terms` (`run.series_terms` 2140), `_sum_view_signature`,
`_refresh_sum_net`, `_sum_hint_at`, `_face_in` (Hilfsfunktion evtl. für Bank-Netze behalten).

### 1.12 Hover-Karte (Z. 2185–2212) — BLEIBT

`hover_pack` (scene_root 11778), `hover_pack_name`.

### 1.13 PRÄGEN und Übertragungs-Zeremonie (Z. 2213–2460) — STIRBT / UMBAU

| Z. | Methode | Schicksal |
|---|---|---|
| 2213 | `pull_lever` (ruft `run.series_terms` 2218, `run.apply_series` 2225, meldet `press_started`) | UMBAU → `run.press_cards(plan, row)` |
| 2244 | `burning` (scene_root 2836, 3087, 3696, 3718, 3723, 7840, 7847) | UMBAU → „Zeremonie läuft“ der blinden Stempel |
| 2250 | `held_faces` (scene_root 3646) | STIRBT |
| 2254, 2259 | `burning_cards` (2967, 3059, 3070), `burn_projection` (2903, 2998) | STIRBT |
| 2263–2290 | `lock_time`, `chamber_open_time`, `chamber_close_time`, `ceremony_time`, `card_beat` | STIRBT |
| 2295–2367 | `_burn_nets_so_far`, `_play_series_ceremony`, `_scan_wait`, `_read_card`, `static _moved_faces` | STIRBT |
| 2385 | `skip_ceremony` (scene_root 3088) | UMBAU (Klick springt ans Ende der blinden Stempel) |
| 2396, 2422 | `_end_ceremony`, `_drop_series` | UMBAU (EIN Aufräum-Pfad) |
| 2442 | `_refresh_preview_net` | STIRBT |
| 2455 | `hand_anchor_px` | STIRBT (nur `pull_lever`) |

### 1.14 Magazin / Shelf / Lieferung (Z. 2462–2795) — BLEIBT

`_build_drawer` 2462, `shelf_rect`, `shelf_rect_global`, `shelf_pit_rect`,
`shelf_column_rect`, `shelf_tray_rects`, `shelf_pit_radius`, `shelf_bar_text`,
`shelf_rows`, `shelf_unit`, `shelf_cell_px`, `shelf_cell_scale`, `shelf_hover_uid_at`,
`_flush_queued_pops`, `drawer_entries`, `expect_pack_delivery`, `deliver_pack`,
`pack_seat_px`, `pack_anchor_px`, `_anchor_for`, `pack_index_of`, `_entry_of`,
`shelf_column_of`, `shelf_cell_of`, `shelf_window_place_of`, `shelf_in_window`,
`shelf_places`, `shelf_window_cards`, `shelf_slot_px`, `shelf_column_count`,
`shelf_scroll_of`, `set_shelf_scroll`, `reset_shelf_scroll`, `shelf_column_tints`,
`arrival_anchor_px`, `_on_scroll_dragged`, `_on_scroll_released`, `wheel_shelf`,
`_clamp_scroll_px`, `shelf_dragging`, `_on_tidy_requested`.
UMBAU nur: `_on_pack_pressed` 2746 (Tipp legt die Karte auf die nächste Scheibe — mit
GEIST), `shelf_column_tints` (falls ausgebrannte/teilgeladene Karten anders leuchten).

### 1.15 Hover und Netz-Hinweise (Z. 2796–2868) — UMBAU

`sync_hover_at` 2800 (scene_root 11675, 11696; ruft `_refresh_sum_net`, `_fill_preview`
→ beides fällt), `_set_hover_slot` 2809 (ruft `_refresh_preview_net`), `net_hint_at` 2819
(11768), `net_hint_owner_at` 2826 (11770), `_net_hint_info` 2830, `face_hit_at` 2845
(11765), `_view_owner` 2856, `static _face_hint` 2860, `static _owner_line` 2866: fragen
heute UPGRADES/Vorschau/Podest-Netz → künftig die sechs Bank-Netze (Zell-Hinweis, GEIST
unter dem Zeiger, Anheften).

### 1.16 Knopf-Stil (Z. 2869–2897) — BLEIBT

`_action_button_new`, `_style_button`, `_button_box`.

---

## 2 · `scripts/scene_root.gd` (18 123 Zeilen)

`#region`-Blöcke mit Werkstatt-Bezug: `DIE ÜBERTRAGUNG` 2807–3157 (fast ganz STIRBT),
`DIE KAMMER` 3850–4025 (ganz STIRBT), `Die GLAS-ANSICHT` 5181–5718 (UMBAU an zwei
Stellen), `Die WUERFEL-BUEHNE` 4689–5179 (zwei Aufrufe räumen), `Der WURF` 4510–4687
(nicht betroffen). Viele Werkstatt-Funktionen stehen außerhalb jeder Region.

### 2.1 Variablen und Konstanten

| Z. | Bezeichner | Schicksal |
|---|---|---|
| 32 | `STAMP_METEOR_GAP` | BLEIBT (Frankiermaschine, Lieferungen) |
| 102 | `WORKSHOP_RIGHT_MARGIN` | BLEIBT |
| 138–139 | `SERIES_FLASH_TIME`, `REVEAL_FLASH_COLOR` | STIRBT (nur `_strike_die` 3028–3029) |
| 142 | `ENGRAVE_HOVER` | STIRBT mit `_spawn_floating_die`/`_bench_hover_target` |
| 144 | `ENGRAVE_DRAG_THRESHOLD` | STIRBT (nur 3213) |
| 146, 153 | `CLAMP_EMITTER_TINT`, `CLAMP_HOVER` | STIRBT |
| 159–160 | `BENCH_CARRY_TIME`, `BENCH_CARRY_PEAK` | STIRBT |
| 165–169 | `DRUM_PIT_AIR`, `DRUM_PIT_GLOW`, `DRUM_PIT_RIM`, `DRUM_HOVER_LIFT` | BLEIBT |
| 173–178 | `CHAMBER_DIE_DROP`, `CHAMBER_DEPTH`, `CABLE_DOCK_TIME`, `CABLE_SQUARE_TIME`, `CABLE_RELEASE_TIME` | STIRBT |
| 179–188 | `DATA_CELL_*`, `CARRY_TIME`, `CARRY_PEAK`, `CARRY_SEAT_SOCKET`, `CARRY_SEAT_PIT` | BLEIBT |
| 284–285 | `drum_spin_index`, `drum_spin_pixel` | BLEIBT (Drehen leerer Scheiben) |
| 422, 436 | `workshop_click_zone`, `workshop_close_rect` | BLEIBT |
| 442–457 | `bench_stage`, `bench_home_stage`, `_bench_homing`, `_bench_die`, `_bench_riding`, `_bench_gen` | STIRBT |
| 464–471 | `shelf_cells`, `socket_cells`, `_carrying`, `socket_uids` | BLEIBT |
| 474–477 | `_light_net`, `_press_gen`, `_sparks` | STIRBT (`_press_gen` als Marke der neuen Zeremonie evtl. behalten; `_sparks` bei Wiederverwendung von `LightSparkView`) |
| 479 | `_hovered_step` | BLEIBT |
| 482 | `_transferring` | UMBAU → „Prägung läuft“ |
| 484 | `drum` | BLEIBT |
| 488–506 | `_cell_returns`, `_pending_cell_pops`, `_rising_packs`, `_data_cell_gen`, `shelf_pits`, `drum_pit`, `shelf_stack` | BLEIBT |
| 678 | `_hovered_pack_uid` | BLEIBT |
| 682–684 | `grabbed_stage`, `grab_start`, `grab_moved` | STIRBT, falls kein Bank-Würfel mehr gegriffen wird (Leser: 2522, 2851–2852, 2899–2900, 3202, 3216, 3221, 10079–10080, 11561, 16804) |
| 688–689 | `focused_stage`, `_die_focus_home` | UMBAU: Inspektion teilt den Glückswürfel (`_luck_focused`), Ort des Würfels offen (Plan 6 „Offen“) |
| 1241–1252 | `_pool_row_px`, `_pool_seam_px` BLEIBT; `_info_rect`, `_equation_px`, `_preview_px`, `_stamp_px` UMBAU (→ `_bank_px`, `_stamp_px`) |
| 2818 | `_burning_cards` | STIRBT |
| 3374 | `podium_stage: StasisEmitter` | STIRBT |
| 3859–3876 | `chamber_pit`, `chamber_rig`, `chamber_floor`, `_chamber_doors`, `_chamber_door_share`, `_chamber_half`, `_chamber_floor_tween`, `CHAMBER_DOOR_SINK`, `CHAMBER_DOOR_EDGE`, `CHAMBER_BRIDGE_WIDE`, `CHAMBER_BRIDGE_THICK`, `CHAMBER_PAD_REACH`, `_chamber_open` | STIRBT |
| 8666–8667 | `storage_bank`, `_storage_bank_key` | STIRBT |
| 8697 | `die_view_dress` | UMBAU (Bank-Körper; siehe 3) |
| 10220–10230 | `BLOCK_VIEW_FLIGHT`, `BLOCK_VIEW_PEAK`, `_block_view_row`, `_block_view_gen`, `_block_view_flown`, `_block_view_home`, `_block_view_ghosts`, `_block_view_homing` | STIRBT, wenn die Block-Ansicht in die Bank aufgeht (Plan 6) |
| 10329–10330 | `BLOCK_CANDIDATE_RIM`, `_block_candidate_seat` | STIRBT |
| 11744–11749 | `INFO_ACT_SHELF`, `INFO_ACT_SLICE`, `INFO_ACT_POOL`, `INFO_ACT_PODIUM`, `INFO_ACT_TOGGLE`, `INFO_ACT_STAMP` | STIRBT mit dem Info-Schirm (Texte evtl. in eine Hinweis-Zeile der Bank) |

Rohling: im Code ist er schon fort (`bench_blank_cell` existiert nicht mehr; kein
Treffer für „Rohling“ in scene_root/workshop_view) — die CLAUDE.md-Texte darüber sind
Geschichte.

### 2.2 Werkstatt-Streifen und Layout (Z. 1160–1420)

| Z. | Funktion | Zweck | Schicksal |
|---|---|---|---|
| 1160–1187 (in `_setup_panels`) | misst Pool-Reihe, ruft `_place_workshop_strip`, `_place_pit_net_field`, `_place_ausgabefach` | Aufbau-Reihenfolge | BLEIBT |
| 1191 | `_place_pit_net_field` | Netz-Feld der Grube | UMBAU: **liest `workshop_window.podium_cell()` (1199)** — braucht ein neues Zellmaß |
| 1209 | `_bake_deck_soon` | backt das Deck; Bauteil „GLEICHUNG“ = `_equation_px` (1225) | UMBAU (Bank ∪ Streifen) |
| 1228 | `_pool_feeder_px` | Fußabdruck der Fassung | BLEIBT |
| 1258 | `_place_workshop_strip` | EINER Schreiber: `drum_layout`, Fenster, Info-Fenster (1276), Deck-Ruhefelder (1281: preview/info/upgrades/podium_stage/podium_net), `_sync_pack_pit`/`_sync_drum_pit`/`_sync_chamber` (1299–1301), Klickzone aus `hit_rects()` (1303–1309), Kamera Weit- (1312–1321, `_equation_px` ∪ `_fach_spot_px`) und Nahsicht (1322–1326) | UMBAU |
| 1331 | `_fach_spot_px` | Schale rechts neben PRÄGEN (`_stamp_px`) | UMBAU: **die Schale braucht einen neuen Ort**, rechts am Pool steht jetzt die Bank; Leser `_place_ausgabefach` 7137, 1315 |
| 1339 | `_world_half` | | BLEIBT |
| 1346–1399 | `_on_shelf_scrolling`, `_on_shelf_scroll_snapped`, `_display_dy_to_world`, `_forward_shelf_drag_mouse`, `_lifted_card_head_px` | Magazin | BLEIBT |
| 1402, 1407 | `_workshop_unit`, `_die_face_px` | | BLEIBT |
| 1416 | `_setup_screen_spill_lights(workshop_corner)` | | BLEIBT |

### 2.3 Eingabe-Verteilung (`_unhandled_input` 2489–2714)

| Z. | Zweig | Schicksal |
|---|---|---|
| 2490–2491 | `drum_spin_index` → `_handle_drum_spin_input` | BLEIBT |
| 2494–2499 | Tray-Zug, Block-Zug | BLEIBT (Tray-Zug auf Block beschränken) |
| 2522–2523 | `grabbed_stage` → `_handle_floating_drag_input` | STIRBT (Bank-Würfel), bzw. UMBAU, falls die Inspektion bleibt |
| 2559–2560 | `_block_view_row >= 0` → `_handle_block_view_input` | STIRBT mit der Block-Ansicht |
| 2597 | `_try_grab_floating_die` | STIRBT/UMBAU (s. o.) |
| 2600 | `_try_start_drum_spin` | BLEIBT |
| 2604, 2609 | `_try_pool_double_click`, `_try_workshop_close_zoom` | BLEIBT |
| 2656–2668 | Rechtsklick: `_leave_die_focus`, `_clear_workshop_target` (2661), Nahsicht zurück | UMBAU (Rechtsklick löst Anheftung/Plan bzw. Block-Wahl) |
| 2698, 2701 | `_try_start_pool_tray_drag`, `_try_start_block_drag` | BLEIBT (Tipp wählt Block) |
| 2710 | `_try_zoom_click` | BLEIBT |

### 2.4 Region DIE ÜBERTRAGUNG und Nachbarn (Z. 2778–3157)

| Z. | Funktion | Zweck | Schicksal | Aufrufer |
|---|---|---|---|---|
| 2778 | `_spawn_floating_die` | Würfel im Stasis-Feld über der Werkbank | STIRBT | 3357, 3480 |
| 2795 | `_bench_hover_target` | Pixel → Schwebepunkt | UMBAU: **`_data_cell_seat` (7912/7913) ist `_bench_hover_target(px, 0.0)` — der Sitz JEDER Magazin- und Walzen-Karte hängt daran**; als reine Projektion behalten (umbenennen), nur die Podest-Aufrufer fallen | 3371, 3381, 3386, 7913, 8729 |
| 2801 | `_on_series_applied` | EIN Aufräum-Pfad nach der Serie | UMBAU → Empfänger der neuen Prägung | Signal 14692 |
| 2821 | `_on_press_started` | Strom/Netz/Funken weg | UMBAU | 14705 |
| 2833 | `_release_failed_press` | Prägen hat nichts gebucht | UMBAU | |
| 2843, 2861 | `_on_chamber_opening`, `_on_chamber_closing` | Würfel sinkt/steigt | STIRBT | 14711–14712 |
| 2879 | `_on_slices_locked` | Scheiben verriegeln, Strom zündet | STIRBT | 14708 |
| 2893, 2911 | `_dock_cables`, `_drop_cables` | Gerüst greift den Würfel | STIRBT | 2827, 3099 |
| 2917 | `_lock_slices` | | STIRBT | |
| 2940 | `_on_stream_passed` | Karte flammt, gibt Zellen ab, brennt aus | STIRBT (Ausbrennen einer Karte wird neu gebraucht: letzte Ladung) | 14709 |
| 2964 | `_stream_stop` | | STIRBT | |
| 2975 | `_burn_out_card` | Karte dimmt und verschwindet | UMBAU/VERLEGEN (ausgebrannte Karte) | |
| 2989 | `_on_stream_struck` | Einschlag am Würfel | STIRBT | 14710 |
| 3009 | `_strike_die` | getroffene Seiten blitzen | UMBAU (Bank-Netze blitzen statt Würfel) | |
| 3038 | `static _face_bonus` | | STIRBT | 3001 |
| 3043 | `_spawn_light_net` | LightNetView | STIRBT | 2949 |
| 3058, 3068 | `_series_tint`, `_series_energy` | | STIRBT | |
| 3077 | `static _drained_mask` | | STIRBT | 2945 |
| 3085 | `_skip_transfer` | | UMBAU | 3094, 3584 |
| 3093 | `_settle_transfer` | EIN harter Aufräum-Pfad | UMBAU | 2802, 2813, 3084, 8037 (`_drop_data_cells`) |
| 3123, 3133 | `_drop_light_net`, `_drop_sparks` | | STIRBT | 2825–2826, 2991, 3014, 3048, 3097–3098, 3788 |
| 3143, 3149 | `_socket_cell`, `_take_socket_cell` | Karte auf Scheibe i | BLEIBT (verlegen aus der Region) | 2922, 2943, 11688, 11874, 11878 |

### 2.5 Schwebende Würfel, Inspektion, Podest (Z. 3157–3660)

| Z. | Funktion | Zweck | Schicksal | Aufrufer |
|---|---|---|---|---|
| 3166 | `_stage_under` | schwebender Würfel unter dem Punkt | STIRBT/UMBAU | 3175, 3194, 8099, 11798 |
| 3180 | `_try_grab_floating_die` | Griff/Doppelklick am Podest-Würfel | STIRBT/UMBAU | 2597 |
| 3210 | `_handle_floating_drag_input` | Zug dreht | STIRBT/UMBAU | 2523 |
| 3226 | `_focus_floating_die` | Inspektion | UMBAU (wohin?) | 3200 |
| 3240 | `_leave_die_focus` | Inspektion zurück; auch GLÜCKSWÜRFEL | BLEIBT | 2657, 10083, 17984, 18004, 18024, 18061 |
| 3260 | `_on_die_stages_changed` | ruft `_rebuild_bench_stage`, `_rebuild_podium_puck`, `_sync_data_cells` | UMBAU (nur `_sync_data_cells`) | 14694 |
| 3267 | `_on_workshop_die_chosen` | Sound, `_sync_bench_migration`, Raster-Gold | UMBAU (Bank zeigt Block) | 14697 |
| 3276 | `_on_workshop_target_changed` | | STIRBT | 14698 |
| 3281 | `_choose_workshop_target` | Wahl über das Fenster | UMBAU (`choose_row`) | 5697 (Glas), 10528 (Pool-Tipp) |
| 3295 | `_wanted_bench_die` | | STIRBT | 3429 |
| 3307 | `_clear_workshop_target` | Abwahl | UMBAU | 2661 |
| 3318 | `_rebuild_bench_stage` | Bühnen-Körper | STIRBT | 3261, 3475, 3477, **4905, 5155** (Würfel-Bühne) |
| 3365 | `_bench_podium_target` | | STIRBT | 2857, 2871, 3346, 3464, 3509, 4018 |
| 3376, 3387 | `_rebuild_podium_puck`, `_seat_podium_puck` | leerer Puck | STIRBT | 3119, 3262, 3412 |
| 3410 | `_seat_bench_place` | EIN Schreiber des Orts | STIRBT | 3471, 3535, 3590 |
| 3416 | `_sync_bench_reflection` | | STIRBT | 2858, 3359, 3413, 3483, 4008, 4023 |
| 3424 | `_sync_bench_migration` | EIN Abgleich Pool ⇄ Podest | STIRBT | 2839, 3121, 3270, 3277, 3478, 3499, 3564, **5496, 5510** (Glas), **16068** (`_on_camera_mode_changed`) |
| 3446 | `_ride_bench_from_pool` | Trage-Bogen hinauf | STIRBT | |
| 3503 | `_land_bench_hard` | | STIRBT | 2823, 3603 |
| 3517 | `_stage_rest` | | STIRBT | 2902, 3511, 3539 |
| 3526, 3553, 3567 | `_ride_bench_to_pool`, `_finish_bench_sink`, `_seat_bench_pool_hard` | Heimflug | STIRBT | |
| 3583 | `_migrate_bench_to_pool` | harter Weg | STIRBT | 3598, **5174** (Würfel-Bühne), 15098 (Kommentar) |
| 3599 | `_reset_bench_migration_hard` | | STIRBT | 3406, 3585 |
| 3629 | `_bench_pool_field` | | STIRBT | |
| 3641 | `_refresh_bench_stage_faces` | | STIRBT | **16095** |
| 3662 | `_sync_data_cells` | EIN Schreiber Magazin + Walze; ruft `_sync_chamber` 3669 | UMBAU (Kammer-Aufruf raus) | viele |
| 3687 | `_sync_drum_state` (je Bild) | `drum.set_lock_state(slot_count, run.drum_slot_price(), run.can_buy_drum_slot())`, `set_powered` | UMBAU (Hauben fallen) | 3715, **11602** |
| 3695 | `_drum_powered` | `run.press_allowed() or burning or _transferring` | UMBAU | |
| 3700 | `_sync_drum` | Walzen-Körper; `WorkshopView.DRUM_SLICES` | UMBAU (3 Scheiben) | 3680 |
| 3722–3769 | `_free_slice_at`, `_try_start_drum_spin`, `_handle_drum_spin_input` | | BLEIBT | |
| 3771 | `_drum_packs` | | BLEIBT | |
| 3780, 3785 | `_world_span`, `_drop_drum` (ruft `_drop_light_net`) | | BLEIBT/UMBAU | 8049 |
| 3797 | `_sync_pack_pit` | | BLEIBT | |
| 3826, 3846 | `_sync_drum_pit`, `_drum_pit_depth` | Graben | BLEIBT (kürzer) | |

### 2.6 Region DIE KAMMER (Z. 3850–4025) — STIRBT ganz

`_sync_chamber` 3879 (Aufrufer 1301, 3669), `_chamber_riding` 3943, `_chamber_down` 3947
(auch in `_sync_die_view_dress` 8727), `_set_chamber_doors` 3951, `_open_chamber_hole`
3960, `_ride_chamber_doors` 3974, `_seat_chamber_hard` 3990 (3940, 3986, 4014),
`_close_chamber_hard` 4011 (3100, 3600, 3857).

### 2.7 Magazin, Walzen-Karten, Lieferung (Z. 4030–4140, 7660–8110)

BLEIBT: `_sync_shelf_stack` 4030, `_shelf_lanes`, `_pit_half`, `_pack_pit_depth`,
`_shelf_lamella_length`, `_warn_shelf_shaft`, `_pack_arrival_px`, `_land_pack_in_magazine`,
`_land_pending_packs`, `_fly_pack_to_magazine` 4129, `_sync_shelf_cells` 7690 (UMBAU in 6b:
Vergleich `cell.stamp_net != pack.stamp_net` 7722, Spawn mit `pack.stamp_net` 7727),
`_shelf_in_window`, `_shelf_seat`, `_shelf_seated`, `_lay_shelf_hard`, `_show_shelf_cell`,
`_on_pack_landed` 7891, `_flush_cell_pops`, `_data_cell_seat` 7912, `_lay_cell_hard`,
`_spawn_data_cell` 7930 (Signatur `net`, `blank` → Stempel/Ladungen in 6b), `_carry_data_cell`
7945, `_still_carrying`, `_settle_carries`, `_return_data_cell` 7988, `_finish_cell_return`,
`_drop_data_cells` 8036 (ruft `_settle_transfer` 8037), `_free_data_cell`,
`_data_cell_apparent_px`, `_data_cell_lying_px`.
UMBAU: `_sync_socket_cells` 7807 (je Scheibe; liest `slotted.stamp_net` 7858; 3 Scheiben),
`_arm_drum_hover` 7870, `_on_pack_unslotted` 7875, `_drum_seat` 7917.
STIRBT: `_bench_stage_under` 8099.

### 2.8 Per-Bild-Abgleiche der Gleichung (Z. 8666–8740)

| Z. | Funktion | liest am Fenster | Schicksal |
|---|---|---|---|
| 8671 | `_sync_storage_bank` | `storage_cells_px`, `storage_tints`, `storage_chips_px` | STIRBT (Aufruf `_process` 11601) |
| 8701 | `_sync_die_view_dress` | `storage_chips_px`, `chamber_rect_px`, `sign_rects_px`, `result_shown`, `bus_paths_px`, `_global(upgrades_net_rect)`, `_global(podium_net_rect)`, `bus_tints`, `stamp_seat_px`, `podium_cell`, `press_spent`, `can_pull`, `podium_stage_center`, `preview_rect_px`, `preview_holes_px`; dazu `_bench_die`, `_chamber_down`, `bench_stage` | UMBAU (Bank-Körper: sechs Netz-Chips, Umschalter, PRÄGEN-Schalter; Aufruf 11603) |

### 2.9 Glas-Ansicht, Pool-Tipp, Block-Ansicht, Tausch (Z. 5181–5718, 10090–10720)

| Z. | Funktion | Zweck | Schicksal |
|---|---|---|---|
| 5270–5285 (in Zwangs-Rahmen) | Zwang rahmt `_preview_px` mit | Vorschau des Neuzugangs | UMBAU (Bank statt Vorschau oder fort) |
| 5362–5365 | Glas liest `workshop.chosen_die()` | Gold-Saum der Wahl | UMBAU |
| 5490–5512 | Glas-Schließen ruft `_sync_bench_migration` | | Aufrufe STREICHEN |
| 5690 | `_on_deck_glass_cell_pressed` | Zell-Tipp wählt Würfel (`_choose_workshop_target` 5697) und fährt an die Werkstatt | UMBAU (wählt Block/Reihe der Bank) |
| 5713 | `_on_deck_glass_reordered` | `run.swap_pool(from, to)` 5716 | UMBAU: nur innerhalb eines Blocks (Welle 3, zugleich mit `GameRun.swap_pool`) |
| 10093 | `_try_start_pool_tray_drag` | Druck merkt Würfel | BLEIBT |
| 10112 | `_block_swap_live` | Block-Tausch erlaubt? | BLEIBT |
| 10122–10205 | `_feeder_local`, `_block_grip_under_pointer`, `_block_of_row`, `_try_start_block_drag`, `_handle_block_drag_input` (ruft `_swap_block_rows` 10177, `_toggle_block_view` 10179), `_end_block_drag`, `_block_row_under_pointer`, `_block_shown_row`, `_block_dice_of_row`, `_block_dice` | Seitenband, Block-Zug | BLEIBT; der Tipp (10179) öffnet künftig den Block in der BANK statt der Block-Ansicht |
| 10233–10298 | `_block_view_allowed`, `_block_tap_live`, `_toggle_block_view`, `_open_block_view`, `_close_block_view`, `_close_block_view_hard` (8449, 8595, 10302, 14735), `_sync_block_view` (`_process` 11605) | Block-Ansicht im Hub | STIRBT (Plan 6: „kann ganz in die Bank aufgehen“) |
| 10332 | `_sync_block_candidate_mark` (`_process` 11606) | grüner Saum des Kandidaten | STIRBT |
| 10348–10406 | `_send_block_dice_home`, `_arc_block_die`, `_block_view_holds` (auch in `_tray_shows` 12601), `_frame_block_view`, `_leave_block_frame` | | STIRBT |
| 10409 | `_handle_block_view_input` (ruft `_swap_into_block` 10432, `_toggle_block_view` 10427) | | STIRBT |
| 10451 | `_swap_into_block` | Vorrats-Würfel ⇄ Bucht, `run.swap_pool` 10470 | STIRBT (Plan 6) |
| 10491 | `_swap_block_rows` | `run.swap_blocks` | BLEIBT |
| 10501 | `_handle_tray_drag_input` | Tipp → `_choose_workshop_target` 10528 | UMBAU (Tipp wählt Block) |
| 10534–10575 | `_note_pool_tap`, `_try_pool_double_click`, `_undo_pool_tap` (liest `chosen_index`, ruft `clear_choice`/`choose_index`) | Doppelklick-Rücknahme | UMBAU |
| 10578–10626 | `_pool_tray_slot_at`, `_end_tray_drag`, `_begin_tray_drag`, `_update_tray_drag`, `_finish_tray_drag`, `_animate_tray_snapback` | Pool-Zug | BLEIBT; `_finish_tray_drag` muß blockfremde Ziele ablehnen |
| 10642 | `_animate_tray_swap` | Tausch im Tray, `run.swap_pool` 10651 | UMBAU (nur im Block) |

`swap_pool`-Aufrufer gesamt: 5716, 10470, 10651 (scene_root); Tests `test_blocks` 31
(1 ⇄ 20, blockfremd!), `test_deck_glass_view` 64 (0 ⇄ 4, gleicher Block).

### 2.10 Klickzonen, Zoom, Hover, Info-Schirm (Z. 11060–11900)

| Z. | Funktion | Schicksal |
|---|---|---|
| 11072–11099 | `_add_zone_shape`, `_add_click_zone`, `_screen_zoom_zone` | BLEIBT |
| 11284 | `_screen_forwards_pixel` (liest `hit_rects()` 11339) | UMBAU (Bank-Rechtecke; die Werkstatt-Ausnahme in *Sichtbar heißt bedienbar* gilt für die Bank) |
| 11364, 11379, 11399 | `_try_workshop_close_zoom`, `_workshop_close_zoom_allowed`, `_workshop_interactive_at` | BLEIBT |
| 11419 | `_workshop_exits_to_pool` | BLEIBT (prüft Inspektion) |
| 11509 | `_wheel_shelf` (Rad; künftig Rad dreht den GEIST über der Bank, Plan 6) | UMBAU |
| 11580 | `_process` | UMBAU, siehe 7 |
| 11665 | `_update_workshop_hover` (je Bild; ruft `sync_hover_at`, `_sync_step_hover`, `_write_workshop_info`) | UMBAU |
| 11701 | `_cell_holds_pointer` | BLEIBT |
| 11708 | `_write_workshop_info` (setzt `workshop.hover_die`, `pack_choice_view.set_pool_die`, `info.set_info`, `info.set_die`) | UMBAU: Info-Teil STIRBT, der `pack_choice_view`-Teil (Würfel-Öffnung) BLEIBT und braucht einen neuen Ort |
| 11734 | `_workshop_hover_die` | UMBAU (nur noch für die Öffnung) |
| 11755 | `_workshop_info_data` | STIRBT |
| 11812 | `_workshop_slice_info` (`run.drum_slot_price` 11824) | STIRBT |
| 11832 | `_waiting_fach_die` | BLEIBT |
| 11841, 11859 | `_stamp_cell_info`, `_cell_face_hint` (`StampNet.cell_hint(StampNet.cell_at(cell.stamp_net, face))` 11867) | UMBAU (Stempel-Zelle der Karte, 6b) |
| 11871, 11885 | `_sync_step_hover`, `_sync_pack_hover` | BLEIBT |

### 2.11 Signal-Verdrahtung und sonstige Stellen

- `_setup`-Block 14688–14718: verbindet `series_applied`, `die_stages_changed`, `die_chosen`,
  `target_changed`, `pack_landed`, `pack_unslotted`, `press_started`, `slices_locked`,
  `stream_passed`, `stream_struck`, `chamber_opening`, `chamber_closing`, `shelf_scrolling`,
  `shelf_scroll_snapped`, setzt `workshop_window.run`. UMBAU zugleich mit den Signalen (1.1).
- 12230–12231: `workshop_window.editing_locked = _dice_editing_locked()` BLEIBT.
- 12587–12603 `_tray_shows(def)`: Ausnahmen `_bench_homing`, `_block_view_holds`, und
  `DiceTrayView.seat_shows(def, def == _bench_die)` — beide Werkstatt-Ausnahmen STERBEN;
  `seat_shows(..., on_bench)` in `scripts/dice/dice_tray_view.gd` 165 verliert den Parameter.
- 5640–5648 `_pool_feeder_marks`: Sitz GEWÄHLT aus `_bench_die`, `_bench_homing`,
  `_pool_pin` → UMBAU (gewählter Block / angeheftete Würfel des Plans).
- 16068 `_on_camera_mode_changed` ruft `_sync_bench_migration` → STREICHEN.
- 16095 ruft `_refresh_bench_stage_faces` → STREICHEN.
- 4905, 5155 (Würfel-Bühne) rufen `_rebuild_bench_stage`; 5174 `_migrate_bench_to_pool` → STREICHEN.
- 16800–16806 `_free_stage` räumt `grabbed_stage`/`focused_stage` → anpassen.
- 15413, 15618, 15660, 15823–15843: Lieferungen ans Magazin (`expect_pack_delivery`,
  `arrival_anchor_px`, `celebrate_workshop_delivery`) BLEIBEN.

### 2.12 Löcher (`scripts/table/table_screen.gd` 250–335, `PERMANENT_PITS` 1507–1514)

| Loch | Nr. | Heute | Schicksal |
|---|---|---|---|
| `PIT_CHAMBER` | 24 | Kammer, Möbel (`PERMANENT_PITS`) | FREI |
| `PIT_NET_TRAY` | 33 | Wanne von ORIGINAL, schon tot im Code (nur `clear_pit`/`set_sunk_floor` in 4002–4003) | FREI |
| `PIT_DRUM` | 20 | Graben der Walze | BLEIBT (kürzer: drei Scheiben) |
| `PIT_AUSLAGE_SEAT0` … +5 | 49–54 | Sitze der Auslage (Würfel-Öffnung UND Block-Ansicht) | BLEIBT (Würfel-Paket); die Block-Ansicht als Nutzer fällt |
| `PIT_ENERGY` | 34 | Akku-Bank (Batterie-Rack) | BLEIBT — NICHT der Speicher der Werkstatt |
| schon frei | 10–15, 36, 55 | | – |

Beide Shader und `MAX_PITS` (56) müssen dafür nicht geändert werden; nur
`PERMANENT_PITS` verliert 24 und 33.

### 2.13 table_screen.gd

- `workshop_window` 213, Aufbau 677: BLEIBT. `place_workshop_window` 1172: BLEIBT.
- `workshop_info_window` 216, Aufbau 684, `place_workshop_info_window` 1182: STIRBT.
- `set_sunk_floor` 3718 (Wanne von ORIGINAL; noch ein Nutzer?) prüfen; `set_deck_quiet_rects`
  1295 BLEIBT (neue Rechtecke).

---

## 3 · `scripts/table/` und verwandte ui-Klassen

| Klasse (Datei, Zeilen) | Schicksal | Nutzer außerhalb der Werkstatt / Bemerkung |
|---|---|---|
| `DrumView` (`drum_view.gd`, 833) | UMBAU: `SLICES` 11 → 3; Hauben STERBEN (`set_lock_state` 229, `hood_shown`, `hood_warns`, `hood_word`, `hood_price_text`, `_build_hood`, `_hood_label`, `_ride_hood`, `locked`, `HOOD_*`, `LOCKED_*`, `WINDOW_LOCKED`, `HOOD_SHADER` = `drum_hood.gdshader`); Strom STIRBT oder wird Zeremonie der blinden Stempel (`light_on/to/hard/off`, `attach_to_light`, `light_stop`, `end_point`, `LIGHT_*`); `set_powered` UMBAU (eine Prägung je Runde); Leseköpfe (`raise_heads`, `lay_head`, `read_head`, `sink_heads`, `heads_hard`) UMBAU/STIRBT | `MagazinTrayDress` liest `EDGE_ON` (44), `LACQUER_SHADER` (74); `DrumFaceDress` liest `rank_tint` (70, 327) — diese Konstanten BLEIBEN |
| `DrumReaderBar` (`drum_reader_bar.gd`, 250) | UMBAU (Nummernband; Platz der Schalter GENAU/BLIND?) | nur DrumView |
| `DrumFaceDress` (`drum_face_dress.gd`, 333) | BLEIBT | **Magazin**: `MagazinTrayDress`, `ShelfStackView` (`face_geometry`, `BLEND_SIDE`) |
| `DieViewDress` (`die_view_dress.gd`, 654) | UMBAU/abspecken: Speicher (`_build_storage` 187, liest `WorkshopView.StorageBody.ROW_CELLS` 211, `StorageBankView.RIM_STEEL` 364), ORIGINAL-Wanne (`_build_original`, `tray_rect`), Hülle, Busse (`_build_buses`, `_bus`), Vorschau (`seat_preview` 450), Ring/Oben-Marke (`mark_up`, `marked_face`) STERBEN; Umschalter (`set_coupler`, `coupler_*`, `_build_coupler`) und PRÄGEN-Schalter (`_seat_switch`, `_build_switch`, `cover_closed`) BLEIBEN; Netz-Chips (`_chip`) als Fassung der sechs Bank-Netze wiederverwendbar | **VERLEGEN/erhalten:** `static net_origin` 177 (PackChoiceView 376), `static net_holes` 469 (PackChoiceView 388), `static cut_plate` 255 (AuslageBody 172), `CHIP_HEIGHT` (scene_root 8692) |
| `StorageBankView` (`storage_bank_view.gd`, 206) | STIRBT | nur scene_root + DieViewDress (`RIM_STEEL`) |
| `ChamberRigView` (`chamber_rig_view.gd`, 452) | STIRBT | nur scene_root; liest `StampNet.FACES` 91 |
| `LightNetView` (`light_net_view.gd`, 310) | STIRBT | nur scene_root; liest `StampNet`, `PressNetView.stamp_net_upright` |
| `LightSparkView` (`light_spark_view.gd`, 112) | STIRBT oder Wiederverwendung für blinde Stempelungen (Funke fliegt auf ein Bank-Netz) | nur scene_root |
| `StampNetOven` (`stamp_net_oven.gd`, 193) | UMBAU (6b): backt Form + Ladungs-Punkte statt Kreuz; `texture`, `bake`, `dress`, `signature`, `span`, `size_px` | `DataCellView` 332, 338 (also Magazin, Walze, Laden, Wetten, Pakete, Schwarzmarkt, Auszahlung); `LightNetView` stirbt |
| `DataCellView` (`data_cell_view.gd`, 863) | UMBAU (6b): `stamp_net` 150 → Stempel + Ladungen, `setup(cell_sort, cell_tier, net, blank)` 195, `has_operator` 240 (liest `KIND_OPERATOR`), `net_face_at` 263 (Seite → Stempel-Zelle), `set_net_drained`/`clear_net_drained`/`net_drained`/`_drain_mask` 302–318 (STIRBT mit der Übertragung → Ladungs-Punkte), `_apply_net_texture` 328, `flare` 409 (BLEIBT) | Nutzer: BetCardStack, BetPrizeView, BetRewardBody, CardPackView, CardRecessView, DrumFaceDress, DrumView, LiftShaftView, MagazinTrayDress, PackDrawerView, PackPitView, SecretShopBody, ShelfStackView, ShopPlaceBody, scene_root |
| `CardPackView` (`card_pack_view.gd`) | UMBAU (6b): `stamp_net = StampNet.empty_net()` 194, Front-Karte `card.setup(..., front.stamp_net)` 478 | Laden, Öffnung |
| `AusgabefachView` (`ausgabefach_view.gd`, 427) | BLEIBT, Ort UMBAU (`_fach_spot_px`) | scene_root |
| `FloatingDie`, `StasisEmitter` (dice/) | BLEIBT (Ausgabefach, Trays, Schwarzmarkt, Bank) | nur der Bühnen-Gebrauch fällt |
| `PackPitView` | BLEIBT (`chamber_pit` fällt als Nutzer) | |
| `ChipFrameView` | BLEIBT (Kammer-Haut fällt als Nutzer) | |
| `AuslageBody` (`auslage_body.gd`) | BLEIBT; Block-Ansicht als Nutzer fällt | |
| `PressNetView` (ui/, 631) | UMBAU/teilweise: `static stamp_net` 306, `stamp_net_upright` 338, `_stamp_cell` 370ff. (Karten-Kreuz) → Stempel-Form (6b); Projektions-/Delta-Netz (`set_projection`-Teil ~500–600) als ORIGINAL/ERGEBNIS-Netz der Bank wiederverwendbar; `FIZZLE_TEXT` BLEIBT (DealDeskView) | DataCellView (`OPERATOR_TINT`, `upright_face_at`), StampNetOven, LightNetView, PackChoiceView 764, DealDeskView, scene_root (`VALUE_TINT`) |
| `WorkshopInfoView` (ui/, 371) | STIRBT als Fenster; **VERLEGEN** der Statiken: `SOULLESS` (DieCardView 154, 276), `pack_info` (PackChoiceView 1438, 1591), `die_info`, `cell_info`, `idle_info` (nur scene_root) | TableScreen 216, 684 |
| `DieInfoBand` (ui/) | BLEIBT (Grube, Glas, Schwarzmarkt) | WorkshopInfoView fällt als Nutzer |
| `BlockSummaryView` (ui/, 288) | UMBAU: Matrix der Bank „vorher → nachher“ für den ganzen Block; Wahl-/Kandidaten-Logik (`pick`, `candidate`, `comparing`, `PICK_HINT`, `CANDIDATE`, `WORSE`) stammt aus dem Block-Tausch | PackChoiceView (Block-Modus), DieCardView, Mock `tools/godot_praegebank_mock_probe.gd` 205–209 |
| `BlockCardView` (ui/) | BLEIBT (statische Rechnungen) | |
| `PackChoiceView` (ui/) | UMBAU: `MODE_BLOCK`, `open_block`, `_block_pick`, `block_pick`, `set_block_pick`, `picked_block_die`, `block_candidate`, `swap_candidate`, `_candidate_net`, `_write_candidate_net`, `BLOCK_CARD_SHARE` STERBEN mit der Block-Ansicht; `compare_option`, `held_option`, `set_pool_die` (Würfel-Öffnung) BLEIBEN; `WorkshopView.empty_net_cross` 757/763 VERLEGEN | |
| `DeckGlassView`/`DiceGridView` | UMBAU klein: Zell-Tipp wählt Block; Reorder nur im Block | |
| `PoolFeederSled`/`PoolFeederFrame` | BLEIBT; Zustand GEWÄHLT aus neuer Quelle | |
| `CameraRig` | BLEIBT: `configure_workshop_target` 467, `configure_workshop_close_target` 475, `zoom_workshop_close/wide`, `workshop_wide_origin`, `die_focus`/`zoom_die_focus` (Glückswürfel); nur die Rahmen-Rechtecke ändern sich | |
| `PcbDeckView` | UMBAU klein: Bauteil „GLEICHUNG“ wird Bank ∪ Streifen | |
| PressPortalView, SeriesScannerView | existieren nicht mehr (nur noch in ui/CLAUDE.md erwähnt) | |

---

## 4 · Leser von `Pack.stamp_net` / `StampNet` außerhalb von data/ und core/ (Arbeitsliste 6b)

| Datei:Zeile | Was |
|---|---|
| `scripts/table/data_cell_view.gd:149–150` | Feld `stamp_net` des Körpers |
| `scripts/table/data_cell_view.gd:201` | `setup`: kopiert Netz oder `StampNet.empty_net()` |
| `scripts/table/data_cell_view.gd:241–242` | `has_operator`: sucht `KIND_OPERATOR` über `StampNet.FACES` |
| `scripts/table/data_cell_view.gd:263–300` | `net_face_at`: Treffer → Seite (Knoten „StampNet“ 266, 286) |
| `scripts/table/data_cell_view.gd:320` | `_drain_mask` über `StampNet.FACES` |
| `scripts/table/data_cell_view.gd:332, 338` | BACKEN: `StampNetOven.texture`/`bake(stamp_net, …)` |
| `scripts/table/data_cell_view.gd:736` | Knotenname „StampNet“ der Netz-Platte |
| `scripts/table/stamp_net_oven.gd:71–172` | ZEICHNEN: `PressNetView.stamp_net_upright`, `StampNet.is_blank`, je Seite `cell_at`/`kind_of`/`is_filled` (Lochkarte: gestanzte Löcher, Kästen, Material), `signature` |
| `scripts/table/card_pack_view.gd:194, 478` | Hülle `StampNet.empty_net()`; Front-Karte `setup(..., front.stamp_net)` |
| `scripts/table/bet_card_stack.gd:32` | Wett-Einsatz-Stapel `setup(..., pack.stamp_net, pack.is_compressed())` |
| `scripts/table/bet_reward_body.gd:404` | Wett-Gewinn `setup(..., pack.stamp_net, pack.is_compressed())` |
| `scripts/table/secret_shop_body.gd:319` | Schwarzmarkt-Ware `setup(..., pack.stamp_net, pack.is_compressed())` |
| `scripts/table/chamber_rig_view.gd:91` | `StampNet.FACES` (stirbt) |
| `scripts/table/light_net_view.gd:85–304` | Summen-Netz der Zeremonie (stirbt) |
| `scripts/ui/press_net_view.gd:306–430` | ZEICHNEN des Karten-Kreuzes (`stamp_net`, `stamp_net_upright`, `_stamp_cell`, Glyphen je Sorte, Pfeile) |
| `scripts/ui/press_net_view.gd:500–590` | Projektions-Netz mit `StampNet.factor_glyph` (Bank) |
| `scripts/ui/pack_choice_view.gd:762–764` | ZEICHNEN: Netz einer Karten-Option `PressNetView.stamp_net(pack.stamp_net, …)` |
| `scripts/ui/pack_choice_view.gd:1440–1441` | TEXT: `StampNet.cell_hint(StampNet.cell_at(pack.stamp_net, _hover_face))` |
| `scripts/ui/secret_shop_view.gd:270` | TEXT: `StampNet.filled_count(card.stamp_net)` im Fach-Text |
| `scripts/ui/deal_desk_view.gd:306–762` | nur `StampNet.KIND_*` für Boss-Stempel-Zellen (BLEIBT, Vokabular) |
| `scripts/ui/workshop_view.gd:1161, 1172` | Vorschau einer überfahrenen Karte (stirbt) |
| `scripts/ui/workshop_view.gd:1650–1651` | `_highlight_faces` (stirbt) |
| `scripts/ui/workshop_view.gd:1958–1959` | `card_data`: `net`, `glyph = StampNet.net_glyph` |
| `scripts/ui/workshop_view.gd:2132, 2371–2379` | Summe / `_moved_faces` (stirbt) |
| `scripts/scene_root.gd:3000, 3079` | `StampNet.FACES` in `_strike_die`/`_drained_mask` (stirbt) |
| `scripts/scene_root.gd:4336` | `_spawn_shop_pack`: Laden-Karte `pack.stamp_net` |
| `scripts/scene_root.gd:6003` | `_spawn_bet_body`: Wett-Körper `top.stamp_net` |
| `scripts/scene_root.gd:7722, 7727` | `_sync_shelf_cells`: Neuaufbau bei geändertem Netz, Spawn |
| `scripts/scene_root.gd:7858` | `_sync_socket_cells`: Karte auf der Walze |
| `scripts/scene_root.gd:8517` | `_drop_pack_options`: Optionen der Karten-Öffnung |
| `scripts/scene_root.gd:11867` | TEXT: `_cell_face_hint` → `StampNet.cell_hint(StampNet.cell_at(cell.stamp_net, face))` |
| `scripts/ui/lexikon.gd:85, 117, 288, 321, 326` | TEXT: Einträge Serie/Presse/Pointer |

Achtung (data/core, nur als Abhängigkeit): `BossStamp` benutzt `StampNet` als
Zell-Vokabular (`KIND_*`, `value_cell`, `material_cell`, `rune_cell`, `dope_cell`,
`factor_cell`, `operator_cell`, `_range`, `_pick_material`, `_pick_rune`, `_roll_float`,
`NUMBER_VALUES`), ebenso `CardStamping` (`KIND_*`, `OP_*`, `kind_of`), `Pack`, `GameRun`
(`OP_BLUEPRINT`). „`StampNet` stirbt“ heißt also: nur das Sechs-Seiten-Netz
(`roll`, Muster, Jackpot, `empty_net`, `FACES`-Logik) — die Zell-Bausteine müssen bleiben
oder vorher umziehen.

---

## 5 · Tests

| Datei | Tests | Schicksal |
|---|---|---|
| `test/integration/test_workshop_series.gd` | 78 | STIRBT ganz (Serie, Podest, Zeremonie); Bank-Tests neu |
| `test/integration/test_workshop_fixed_layout.gd` | 29 | STIRBT großteils (Podest/Kammer, 31× `podium`, 13× `chamber`); Magazin-Teile umziehen |
| `test/unit/test_workshop_drum_layout.gd` | 21 | UMBAU (neue `drum_layout`-Kette) |
| `test/integration/test_workshop_view.gd` | 11 | STIRBT/UMBAU (Zellhinweis, Stage, Stempel-Aufschrift) |
| `test/unit/test_workshop_info_view.gd` | 11 | STIRBT (Statiken-Tests mit umziehen) |
| `test/integration/test_storage_bank_view.gd` | 6 | STIRBT |
| `test/integration/test_die_view_dress.gd` | 12 | teilweise (Speicher/Kammer fallen, Koppler/Schalter bleiben) |
| `test/integration/test_chamber_rig_view.gd` | 11 | STIRBT |
| `test/integration/test_light_net_view.gd` | 9 | STIRBT |
| `test/integration/test_light_spark_view.gd` | 6 | STIRBT oder BLEIBT bei Wiederverwendung |
| `test/integration/test_drum_view.gd` | 26 | teilweise (Hauben, Strom, sechs Scheiben) |
| `test/integration/test_drum_reader_bar.gd` | 7 | teilweise |
| `test/integration/test_press_net_view.gd` | 32 | teilweise (Karten-Kreuz stirbt, Projektion bleibt; 5× `SeriesResolver`) |
| `test/integration/test_data_cell_view.gd` | 50 | teilweise (Netz/Oven/Drain ~18× `StampNet`) |
| `test/unit/test_stamp_net_oven.gd` | 10 | UMBAU (6b) |
| `test/integration/test_pack_choice_view.gd` | 32 | teilweise (Block-Kandidat/-Wahl; `compare_option` der Öffnung bleibt) |
| `test/integration/test_block_summary_view.gd` | 4 | UMBAU (Kandidat/Wahl) |
| `test/integration/test_pack_drawer_view.gd` | 41 | teilweise (`StampNet`, `compress`, `WorkshopView`) |
| `test/integration/test_card_pack_view.gd` | 24 | teilweise (6b) |
| `test/integration/test_bet_card_stack.gd`, `test_card_recess_view.gd` | 2 / 4 | teilweise (6b) |
| `test/integration/test_dice_tray_holes.gd` | 11 | teilweise (2 Tests `on_bench` an `seat_shows`) |
| `test/integration/test_die_card_view.gd` | 7 | klein (`WorkshopInfoView.SOULLESS`) |
| `test/integration/test_die_value_override.gd` | 10 | prüfen (`PressNetView`) |
| `test/integration/test_table_screen.gd` | 57 | klein (`place_workshop_window`, ~8 Stellen) |
| `test/integration/test_deck_glass_view.gd` | 20 | BLEIBT (`swap_pool(0, 4)` im Block) |
| `test/unit/test_blocks.gd` | 8 | teilweise: `test_swap_pool_exchanges_two_dice_and_nothing_else` tauscht 1 ⇄ 20 (blockfremd) — bricht in Welle 3 |
| `test/integration/test_bench_ride_pit.gd`, `test_floating_die_focus.gd` | 4 / 5 | BLEIBT (testen LiftShaftView bzw. FloatingDie, nicht das Podest) |
| `test/unit/test_series_resolver.gd` | 58 | STIRBT (Welle 4), außer was `CardStamping` noch von `SeriesResolver` liest (`FIZZLE_*`, `round_to_digit`) |
| `test/unit/test_series_session.gd` | 27 | STIRBT |
| `test/unit/test_stamp_net.gd` | 20 | großteils STIRBT (Zell-Bausteine bleiben) |
| `test/unit/test_compression.gd` | 3 | STIRBT |
| `test/unit/test_game_run.gd` | 179 | teilweise (`series_slots`, `apply_series`, `drum_slots`) |
| `test/unit/test_fourth_wave_effects.gd`, `test_new_deals.gd`, `test_contract_boosters.gd`, `test_essence_immutability.gd` | 37/26/23/13 | teilweise (je 1–3 `apply_series`/`press_allowed`) |
| `test/unit/test_pack.gd`, `test_card_pack.gd`, `test_secret_shop.gd`, `test_side_bet.gd` | 31/18/51/55 | teilweise (Netz der Karte) |
| `test/unit/test_boss_die.gd`, `test_boss_stamp.gd`, `test_deal_desk_view.gd`, `test_route_choice_view.gd`, `test_boss_die_view.gd` | – | BLEIBT (nur `StampNet.KIND_*` / Boss-Stempel) |

Fehltreffer: `test_charm_catalog` („echo_chamber“), `test_material_effects`.

---

## 6 · tools/

| Datei | hängt an | Schicksal |
|---|---|---|
| `tools/sim/sim_run.gd` | `apply_series`, `buy_drum_slot`, `drum_slot`, `compress` | UMBAU (Welle 4, Plan 5: neu eichen) |
| `tools/sim/sim_bot.gd` | `StampNet` ×9, `stamp_net` ×2 | UMBAU |
| `tools/sim/sim_bot_gierig.gd` | `series_slots`, `resolve_series`, `buy_drum_slot` | UMBAU |
| `tools/sim/sim_bot_zufall.gd` | `series_slots`, `buy_drum_slot` | UMBAU |
| `tools/sim/report.py` | `drum_slot` ×4 | UMBAU |
| `tools/godot_layout_e_probe.gd` | Podest, `WorkshopInfoView`, `DieViewDress` | tot |
| `tools/godot_dieview_embed_probe.gd` | Podest, `pull_lever`, `DieViewDress` | tot |
| `tools/godot_drum_lock_probe.gd` | `buy_drum_slot`, `pull_lever` | tot |
| `tools/godot_drum_rotor_probe.gd` | `buy_drum_slot`, `DrumView`, `pull_lever` | UMBAU oder tot |
| `tools/godot_inspector_probe.gd` | `WorkshopInfoView` | tot |
| `tools/godot_storage_board_probe.gd` | Speicher | tot |
| `tools/godot_block_compare_probe.gd`, `godot_auslage_probe.gd`, `godot_hub_opening_probe.gd`, `godot_open_compare_probe.gd` | Block-Kandidat/-Wahl | teilweise tot (Block-Teile) |
| `tools/godot_magazin_lack_probe.gd`, `godot_pool_feeder_probe.gd` | `WorkshopView` (Layout) | prüfen |
| `tools/godot_material_crystal_probe.gd`, `godot_premium_media_probe.gd`, `godot_rune_stone_probe.gd` | `stamp_net` der Träger | UMBAU (6b) |
| `tools/godot_boss_stamp_probe.gd` | `StampNet.KIND_*` | BLEIBT |
| `tools/blender_data_media_export.py` | Erwähnung `StampNet` | nichts |
| `tools/godot_praegebank_mock_probe.gd`, `godot_karten_stempel_mock_probe.gd` | neue Mock-ups (ungetrackt) | Vorlage |

---

## 7 · Risiken und Reihenfolge für scene_root

### 7.1 Per-Bild-Abgleiche, die sterbende Fenster-Methoden rufen (`_process` 11580–11615)

| Aufruf in `_process` | ruft am Fenster | muß fallen mit |
|---|---|---|
| `_update_workshop_hover()` 11586 | `sync_hover_at`, `shelf_hover_uid_at`, `slot_at`; über `_write_workshop_info`: `hover_die`, `chosen_die`, `press_slot_uids`, `press_spent`, `stamp_blocker`, `face_hit_at`, `net_hint_at`, `net_hint_owner_at`, `hover_pack`, `sign_rects_px`, `die_view_label`, `stamp_seat_px`, `stamp_label`, `slot_count`, `slice_rect`, `_global`; am Info-Fenster `set_info`, `set_die` | Info-Schirm, Vorschau, Podest |
| `_sync_storage_bank()` 11601 | `storage_cells_px`, `storage_tints`, `storage_chips_px` | Speicher |
| `_sync_drum_state()` 11602 | `slot_count`, `burning`; am Lauf `drum_slot_price`, `can_buy_drum_slot`, `press_allowed` | Scheiben-Kauf, Zeremonie |
| `_sync_die_view_dress()` 11603 | 15 Fenster-Methoden (siehe 2.8) + `_bench_die`, `_chamber_down`, `bench_stage` | Speicher, Kammer, Podest, Vorschau, Busse |
| `_sync_block_view()` 11605, `_sync_block_candidate_mark()` 11606 | PackChoiceView-Block | Block-Ansicht |
| `_sync_pool_feeder()` 11610 | `_pool_feeder_marks` liest `_bench_die`, `_bench_homing` | Podest |
| `_sync_screen_action_buttons`, `_sync_pack_areas` | `_wanted_bench_die`-Pfade über `_opening_in_use` | prüfen |

Ein `WorkshopView` ohne `storage_chips_px()` läßt `_sync_die_view_dress` heute still
aussteigen (8705–8707) — beim Abriß also ZUERST die Abgleiche in scene_root kappen,
DANN die Fenster-Methoden löschen, sonst knallt der Boot (Tests parsen scene_root nicht!).

### 7.2 Was zusammen fallen muß (eine Welle, ein Boot)

1. **Podest-Kette**: `bench_stage`, `bench_home_stage`, `_bench_die`, `_bench_homing`,
   `_bench_riding`, `_bench_gen`, `podium_stage` + alle Funktionen 3295–3660 +
   Aufrufe in 2839, 3121, 4905, 5155, 5174, 5496, 5510, 16068, 16095 + `_tray_shows`
   (12597) + `_pool_feeder_marks` (5647) + `_sync_die_view_dress` (8716, 8727–8738) +
   `_workshop_info_data` 11798 + `DiceTrayView.seat_shows(..., on_bench)` +
   `WorkshopView.target_die/seated_die/podium_*`. NICHT mitlöschen: `_bench_hover_target`
   (2795) — `_data_cell_seat` (7913) setzt damit jede Karte.
2. **Kammer + Übertragung**: Region DIE KAMMER, Region DIE ÜBERTRAGUNG (ohne
   `_socket_cell`/`_take_socket_cell`), `_drop_light_net` in `_drop_drum` 3788,
   `_settle_transfer` in `_drop_data_cells` 8037, Signale `chamber_*`, `slices_locked`,
   `stream_*` samt Verdrahtung 14707–14712, `_sync_chamber` in 1301/3669, `PIT_CHAMBER`
   aus `PERMANENT_PITS`, `WorkshopView`-Zeremonie 2213–2455, `ChamberRigView`,
   `LightNetView`. Die neue Zeremonie (blinde Stempel) braucht einen EIGENEN harten
   Aufräum-Pfad an DENSELBEN Stellen (Laufwechsel 8037, Zurren, Ladenschluß).
3. **Speicher + UPGRADES + Busse**: `StorageBody`, `TraceLayer`, `_build_storage`,
   `_build_traces`, `storage_*`, `bus_*`, `_sum_*`, `StorageBankView`,
   `_sync_storage_bank`, DieViewDress-Teile; `DieViewDress._build_storage` liest
   `WorkshopView.StorageBody.ROW_CELLS` → beide Seiten gleichzeitig.
4. **Vorschau + Info-Schirm**: `_build_preview`/`_fill_preview`/…, `WorkshopInfoView`
   (Fenster in TableScreen 216/684/1182), `_write_workshop_info` (der
   `pack_choice_view.set_pool_die`-Teil MUSS weiterleben), `_workshop_info_data`,
   `INFO_ACT_*`, `_preview_px` im Zwangs-Rahmen 5278. Statiken von `WorkshopInfoView`
   vorher verlegen (PackChoiceView, DieCardView).
5. **Scheiben-Kauf**: `_build_unlock` & Co., `DrumView`-Hauben, `_sync_drum_state`,
   `_workshop_slice_info`, `GameRun.buy_drum_slot/drum_slot_price/can_buy_drum_slot`
   (core-Seite gleichzeitig mit `sim_*`).
6. **Block-Ansicht + Tausch**: 10220–10490, `_handle_block_view_input` im
   `_unhandled_input` 2559, `_close_block_view_hard` 8449/8595/14735,
   `_block_view_holds` in `_tray_shows`, PackChoiceView `MODE_BLOCK` & Kandidat,
   `_write_workshop_info` (Block-Zweig 11714–11722). `swap_pool`-Beschränkung in
   GameRun UND Aufrufer 5716/10651 UND `test_blocks` in EINER Welle (Plan 9).

### 7.3 Stolpersteine

- `_place_pit_net_field` (1199) mißt die Zelle des GRUBEN-Netzes an
  `WorkshopView.podium_cell()`; der Wert kommt aus `drum_frame["podium_net"]`. Ohne
  Ersatz (z. B. Würfelfläche × `PODIUM_FACE_GAIN` oder die Bank-Zelle) ändert sich die
  Grube still.
- Die SCHALE (`AusgabefachView`) steht rechts neben PRÄGEN (`_fach_spot_px` aus
  `_stamp_px` + `FACH_UNITS`); PRÄGEN zieht in den Streifen unter die Bank — der Platz
  der Schale und der Rahmen des ZWANGS (Pool-Loch ∪ Schale ∪ Vorschau, 5270–5285) müssen
  neu entschieden werden.
- Deck-Bake (`_bake_deck_soon` 1225) und Ruhefelder (1281) lesen `_equation_px` bzw.
  `frame["preview"/"info"/"upgrades"/"podium_stage"/"podium_net"]` — ein fehlender
  Schlüssel im neuen `drum_layout` ist ein Laufzeitfehler beim Aufbau.
- `WorkshopView.empty_net_cross`, `text_block_lines`, `DRUM_AIR`, `DRUM_SIDE_AIR`,
  `GOLD/TEXT_COLOR/MUTED_COLOR`, `DieViewDress.net_origin/net_holes/cut_plate/CHIP_HEIGHT`,
  `WorkshopInfoView.SOULLESS/pack_info`, `DrumView.EDGE_ON/LACQUER_SHADER/rank_tint` sind
  Fremd-Abhängigkeiten: nicht mitlöschen.
- `CardStamping` (neu, core) liest `SeriesResolver.FIZZLE_*` und `round_to_digit`;
  `BossStamp` lebt von `StampNet`-Zellbausteinen — `SeriesResolver`/`StampNet` dürfen in
  Welle 4 nur ausgedünnt, nicht gelöscht werden, solange das nicht umgezogen ist.
- Die Inspektion (`_focus_floating_die`, `focused_stage`) teilt `_leave_die_focus` mit
  dem Glückswürfel; ohne Podest gibt es keinen Würfel mehr, der hineinführt (Plan 6
  „Offen“). `camera_rig.die_focus` bleibt.
- `_transferring` und `workshop.burning()` sperren heute Drehen (`_free_slice_at`),
  Greifen (`_try_grab_floating_die`), Magazin (`shelf_locked`) und den Strom der Walze;
  die neue Zeremonie braucht dieselbe EINE Frage.
- Laut CLAUDE.md parsen Tests `scene_root.gd` nie: nach jeder scene_root-Welle einmal
  headless booten (`--quit-after 200`).

### 7.4 Empfohlene Reihenfolge (Welle 3/4)

1. **Fenster neben dem alten bauen** (Welle 2b): `WorkshopView` bekommt Bank-Layout und
   Plan-Zustand ZUSÄTZLICH; `drum_layout` liefert neue Schlüssel plus (übergangsweise)
   die alten, damit scene_root bootet.
2. **scene_root auf die Bank umstellen** (Welle 3): Tipp/Glas/Feeder wählen den Block;
   `_place_workshop_strip` liest `bank`; neuer Körper (abgespeckte `DieViewDress`),
   Geist/Anheften/Rad; neue Zeremonie samt hartem Pfad; Walze 3 Scheiben;
   `swap_pool`-Beschränkung samt Aufrufern und `test_blocks`.
3. **Abgleiche kappen** (Welle 4, erst scene_root): `_process`-Aufrufe
   `_sync_storage_bank`, `_sync_block_view`, `_sync_block_candidate_mark`, die
   Podest-Teile von `_sync_die_view_dress`, `_write_workshop_info`; dann die Ketten
   7.2-1 bis 7.2-6 in dieser Reihenfolge: Kammer/Übertragung → Podest → Vorschau/Info →
   Speicher/Busse → Scheiben-Kauf → Block-Ansicht. Nach jeder Kette Boot.
4. **Dann Fenster und Körper löschen** (`StorageBankView`, `ChamberRigView`,
   `LightNetView`, ggf. `LightSparkView`, `WorkshopInfoView` nach Verlegen der Statiken,
   `TraceLayer`, `StorageBody`), `PERMANENT_PITS` ohne 24/33, Tests aus 5, Proben aus 6.
5. **Zuletzt core/data** (`SeriesResolver`, `StampNet`-Netzteil, `compress`,
   `series_slots`, `buy_drum_slot`) samt Simulator; CLAUDE.md der Wurzel (Punkte
   *Die WERKSTATT in LAYOUT E*, *Das PODEST IST die KAMMER*, *Die KAMMER steht …*,
   *Der DOPPELKLICK …*, *Scheiben freischalten*, *Die WERKSTATT ist eine SERIENSCHALTUNG*,
   *Der INSPEKTOR und die LUPE*, *Die AUSLAGE* (Block-Teil), *Sichtbar heißt bedienbar*
   (Werkstatt, Block-Ansicht), *Der VORRAT spielt in BLÖCKEN* (Tausch)), `scripts/ui/CLAUDE.md`
   (Zeilen 5, 9–10, 60, 63) und `scripts/table/CLAUDE.md` (Zeilen 40, 44, 49, 96).
