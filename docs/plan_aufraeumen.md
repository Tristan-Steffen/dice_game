# Plan: Cleanup (dead code, obsolete code, duplicates)

Started 2026-12-07. Goal: shrink the code without changing behaviour. Remove what
nothing uses anymore, remove what is left over from features that are gone (the
"ist gestorben" parts of the CLAUDE.md files), and merge duplicated code.
New mechanics, retuning and design changes are out of scope.

## Starting point (measured 2026-12-07)

| Area | Files | Lines |
|---|---|---|
| `scripts/scene_root.gd` | 1 | 20,492 |
| `scripts/table/` | 65 | 32,882 |
| `scripts/ui/` | 44 | 17,927 |
| `scripts/core/` | 22 | 13,063 |
| `scripts/data/` | 15 | 5,370 |
| `scripts/dice/` | 8 | 2,754 |
| `tools/` | 58 `.gd` probes, 72 `.py` | |
| `test/` | 172 unit, 191 integration | |
| `docs/` | 54 plans | |

Scanner: `python tools/dead_code_scan.py <report.txt>` (counts words, so it
under-reports: a name that is also used in another file, such as `seat`, is
never reported). First run:

- **85 dead symbols**: declared, referenced nowhere (scripts, scenes, tests, tools).
- **259 symbols used only by tests**: the game never calls them.
- **8 symbols used only by `tools/` probes.**
- **4 duplicated function bodies** (exact copies, 6 lines or more).
- **1 script nothing references** (`ui/press_portal_view.gd`).

## Ground rules for every wave

- Do not start while there are uncommitted changes. Right now there are 10 changed
  files (series_resolver/pack/stamp_net and their tests); commit them first.
- One wave = one commit, with a green suite (see *Commands* in `CLAUDE.md`: work
  with `-gselect`, run the full suite ONCE at the end, boot once if
  `scene_root.gd` changed, `--quit-after` every time, nothing in the background).
- Before deleting anything: `grep -rnw <name> scripts test tools *.tscn scenes`,
  and also look for string references (`call("…")`, `has_method("…")`,
  `connect("…")`, `get("…")`, connections in `.tscn` files).
- Check every GUT log with `grep -c "Ignoring\|Parse Error"`: a test script that
  no longer parses is skipped and the summary still reports a pass.
- If a removed name appears in a folder `CLAUDE.md`, update that sentence too, or
  move it to the "is history" part. Comments follow the comment rule (short German
  one-liners).

## Wave 1: Dead symbols (low risk, mechanical)

**Done 2026-12-07**: 97 symbols and `ui/press_portal_view.gd` removed in four scan rounds
(the first 84 left 12 more dead: the slot-machine fly helpers `_fly_slot_*`,
`_meteor_index`, `TableScreen.slot_prize_comet`/`slot_pack_comet`, and a few constants);
42 files, −579 lines, suite 3,652/3,652 green, boot clean. Still open:
`press_net_view.fit_font_size` (the file had uncommitted changes from other work). Now
used only by tests, so they move to Wave 3: `ShelfStackView.plate_bounds`,
`TableScreen.slot_pay_comet`. A stale agent worktree is still lying around in
`.claude/worktrees/agent-ac4950e34e8884482/` (old copy of the scripts; delete it).

Delete the 85 symbols, folder by folder, bottom-up: `data/` → `core/` → `dice/` →
`table/` → `ui/` → `scene_root.gd`. After each deletion, rerun the scanner:
removing one function can make its helpers dead too (repeat until nothing new appears).
Watch out for:
- `const`s that are only spelled out in shaders or `.tres` files (the scanner
  counts them, but double-check by hand),
- `_on_*` handlers that are connected by string,
- `sfx_bank.gd` `C4`/`F5`: a note table. Delete only if the whole table is unused.

Current list (file: symbol (line)):

- `core/game_run.gd`: func blind_hint (Z. 451), func shop_tier_weights (Z. 518), func run_chart (Z. 2367), func raise_blind (Z. 2556)
- `core/side_bet.gd`: const CARD_PACK_MIN (Z. 55)
- `data/rune.gd`: func _spoke (Z. 243)
- `dice/die_face_display.gd`: const BIG_GUARD_DIGITS (Z. 140)
- `scene_root.gd`: func _on_slot_spin_paid (Z. 2493), func _place_vitrine (Z. 4406), func _wire_shafts (Z. 4417), func _bet_shaft_riding (Z. 7004), func _on_slot_cashed_out (Z. 7854), func _on_slot_prize_dispatched (Z. 7861), func _pack_choice_rect (Z. 9135), func zone_ride_time (Z. 9795), func _lay_disk_on (Z. 12373)
- `table/auslage_body.gd`: const SEAT_WALL (Z. 17), func rim_of (Z. 205)
- `table/bet_reward_body.gd`: const BOARD (Z. 28)
- `table/camera_rig.gd`: func configure_slots_target (Z. 447)
- `table/case_show.gd`: func play_rattle (Z. 96)
- `table/charm_reader_view.gd`: func set_shell (Z. 155), func port_global_position (Z. 196)
- `table/charm_row_view.gd`: func text_global_position (Z. 506)
- `table/chip_tray_view.gd`: func groove_point (Z. 380), func exit_point (Z. 387)
- `table/combo_part_body.gd`: func slab_mesh (Z. 78)
- `table/data_cell_view.gd`: func has_core (Z. 596)
- `table/drum_view.gd`: func flash_share (Z. 547)
- `table/energy_bank_view.gd`: const BLADE_BODY (Z. 65)
- `table/hub_view.gd`: const GOLD_COLOR (Z. 40), const NO_VALUE (Z. 106)
- `table/jukebox_changer.gd`: const MAST_OVERLAP (Z. 22)
- `table/jukebox_view.gd`: func section_extent (Z. 457)
- `table/labor_body.gd`: func hover_card (Z. 577), func start_point (Z. 673), func _busy (Z. 891)
- `table/magazin_tray_dress.gd`: const INSIDE_GLOW (Z. 51)
- `table/sfx_bank.gd`: const C4 (Z. 20), const F5 (Z. 27)
- `table/shelf_stack_view.gd`: const HIGHLIGHT_GAIN (Z. 51), func plate_span (Z. 383), func plate_center (Z. 387)
- `table/stamp_net_oven.gd`: const CLAY_RIM (Z. 28)
- `table/table_screen.gd`: func labor_hint_text (Z. 1205), func deck_view (Z. 1553), func money_travel_time (Z. 3331), func part_hint_shown (Z. 3960)
- `table/treasure_chest_view.gd`: const TOP_RANK (Z. 12)
- `table/vitrine_view.gd`: func recess_slots (Z. 395), func sync_recessed (Z. 399), func hovered_item (Z. 414), func bowl_settled (Z. 421), func body_count (Z. 982)
- `ui/block_strip_view.gd`: func now_text (Z. 54)
- `ui/casino_style.gd`: func style_rich_body (Z. 201)
- `ui/die_net_view.gd`: const TRAY_TILE (Z. 13)
- `ui/labor_view.gd`: func units_at (Z. 102)
- `ui/luck_station_view.gd`: func seat_radius (Z. 102)
- `ui/pack_choice_view.gd`: func block_number (Z. 533), func hovered_index (Z. 774), func slot_rim (Z. 829), func energy_text (Z. 1316)
- `ui/pack_drawer_view.gd`: const RIM_BASE (Z. 197), const WELL_SHADOW (Z. 201), const WELL_SHEEN (Z. 202)
- `ui/press_net_view.gd`: func fit_font_size (Z. 274)
- `ui/press_portal_view.gd`: class_name PressPortalView (Z. 1)
- `ui/secret_shop_info_view.gd`: func showing (Z. 184)
- `ui/secret_shop_view.gd`: const BAY_PITCH (Z. 29), const BAY_RIM (Z. 32), const BAY_Y (Z. 33), func label_rect (Z. 105), func card_slot_index (Z. 238)
- `ui/shop_controller.gd`: const FULL_TAG (Z. 49), const CARD_MARGIN (Z. 849)
- `ui/side_bet_panel.gd`: const STAKE_SHARE (Z. 63), func chips_width (Z. 662)
- `ui/workshop_view.gd`: func original_net_rect (Z. 524), func net_tray_px (Z. 584), func lift_rect_px (Z. 607), func auslage_info_px (Z. 611), func auslage_keys_px (Z. 614), func card_net_cell (Z. 1414), func drum_end_px (Z. 2545)

Also used only by probes (delete together with the probe if it is obsolete, see
Wave 6): `scene_root.labor_rect_px/labor_staged/labor_picking`,
`magazin_tray_dress._wedge`, `pack_choice_view.bay_grid`,
`secret_shop_view.reroll_offer`, `workshop_info_view.title_font_size`,
`workshop_view.equation_area_px`.

## Wave 2: Dead subsystems (needs a player decision before deleting)

These are whole parts of the game the CLAUDE.md files call dead or unreachable,
but whose code is still built or kept:

1. **Fumble slot machines** (`ui/slot_bank_view.gd` 938 lines, `core/slot_machine.gd`,
   `core/slot_prize.gd`, `TableScreen.slot_bank_window` is still BUILT, the
   `scene_root` handlers `_on_slot_spin_paid`/`_on_slot_cashed_out`/`_on_slot_prize_dispatched`,
   about 80 lines in `scene_root` that mention slots, `CameraRig.configure_slots_target`,
   station `SLOTS`, `Charm.FEATURE_SLOT_MACHINE`, references in `GameRun` and
   `pack_icon_renderer`, and their tests). Per the CLAUDE.md they "stay in place".
   **DONE 2026-12-07** (player: "Delete them"): scripts, tests, the Freispiel charm,
   the `free_spin` model and its textures, the `slot_spin`/`slot_win` sounds and
   station `SLOTS` are gone.
2. **`table/vitrine_view.gd` (1,105 lines)**: never instantiated. Only static helpers
   are still used (`shaft_depth()`, `SHAFT_ROOM`, `take_out_time()`, type
   annotations in `_place_vitrine`/`_wire_shafts`, which are themselves dead). Move
   the statics to `LiftShaftView` (or a small `Shafts` helper class), then delete
   the file. `ausgabefach_view.gd` refers to it, so check that next.
   **DONE 2026-12-07**: `FLOOR_CLEAR`, `SHAFT_ROOM`, `content_depth()` and
   `standard_depth()` moved to `LiftShaftView`; the rest was inlined; the class,
   `test_vitrine_view.gd` and the Vitrine tests in `test_vitrine_geometry.gd` are gone,
   and so are `LiftShaftView.take_cycle_time` and `ShopController.KIND_*`, which only
   it used.
3. **`ui/press_portal_view.gd`**: referenced nowhere. Delete it.
4. **Mechanics whose effect is dead** (CLAUDE.md "OFFEN"): the Wett-Schub raised
   the series cap, which is a hard 6 now. Either remove the effect and its text, or
   give it a new one (a design question, not cleanup). Erdungsklemme: it works again
   since the press is limited to once per round, so the "wirkungslos" note in the
   Serienschaltung section is stale. Fix the doc only.
   **DONE 2026-12-07**: the Wett-Schub code was already gone; both notes in the root
   CLAUDE.md are fixed.
5. **History stubs**: look for remaining traces of features the CLAUDE.md files
   list as gone (Ladung/charge, Hitze/heat, Rohling/blank, Walze/Kartei/Turm,
   Taktgeber, Paket-Lager, Holo-Emitter, Multiplikator-Netz, Glas-Karte,
   Lupe/Block-Auskunft, RasterSwitchView, …). For each, grep the code names the
   CLAUDE.md gives (`KIND_BLANK`, `compressing`, `heat`, `projecting`, `HOLO_`,
   `store_`, `PIT_STORE_`, `raster_area_px`, `set_view_label`, …). Anything still
   found is dead or a forgotten branch.
   **DONE 2026-12-07**: 364 names checked; the only real leftover was
   `GameRun.heat_disabled_parts` (Hitzestau's old "stilllegen", no writer since
   2026-11-25), now removed. `BlockCardView` is a misnamed but live static helper
   (used by `BlockSummaryView` and `PackChoiceView`); renaming it is left open.

## Wave 3: Test-only API (259 symbols)

Go through the report section `testonly` file by file. For each symbol decide:
- **Keep**: a legitimate read-only query that tests use to check state (e.g.
  `part_rect`, `*_state()`). Leave it.
- **Remove**: left over from a removed feature or replaced by a newer path. Delete
  the symbol AND the test that only covers it.
- **Doubled**: a test helper that duplicates production logic. Make the test use
  the production path.
Hot spots: `energy_bank_view` 10, `drum_view` 10, `workshop_view` 9,
`pack_choice_view` 8, `table_screen` 8, `luck_station_body` 8, `lift_shaft_view` 8,
`combo_part_body` 8, `chip_tray_dress` 8, `game_run` 8.

**DONE 2026-12-07** (248 symbols outside the files then being edited): removed
`GameRun.luck_hint`/`luck_die_hint`/`labor_merge_preview` (tests use `labor_merge`),
`DiceOffer.roll_reward_die`, `FaceValue.inline`, `CaseShow.rattle_time`/`launch_beat`,
`ChipTrayView.set_pocket_limit`/`pocket_end_z`, `SideBet.DICE_PACK_MIN`,
`CharmEffects.take_income`, `TableScreen.meteor_comet`/`shop_bay_pit`,
`WorkshopView.shelf_overflow`, `AusgabefachView.spot_beside`/`POOL_GAP`, and all of
`DiceRowView` except `eye_total`/`CHIP_BORDER`. Everything else stays as a state
query or test seam (`slot_pack_from_stack`, `meteor_route`, the CharmEffects sums).
Not looked at: `pack_choice_view`, `block_summary_view`, `auslage_body` (being edited).

## Wave 4: Duplicates

Exact copies (from the scanner):
1. `scene_root._remap_breakdown_to_slots` = `RoundEngine._remap_breakdown_to_slots`
   (22 lines), and `_pool_material_faces` (8 lines). `RoundEngine` mirrors the hand
   rules of `scene_root` on purpose (simulator, `docs/plan_balance_simulator.md`),
   including mirrored constants (`HAND_SIZE`, `MONEY_PER_*`, `NO_HAND_DICE`).
   Target: make the pure rules `static` in `RoundEngine` (core/) and have `scene_root`
   call them, so the mirror table disappears instead of growing. Allowed by the
   layer rule (`scene_root` may use `core/`).
2. Audio synthesis `_render` exists 3 times (`case_show.gd`, `score_audio.gd`,
   `sfx_bank.gd`, 15 lines each). Make one static helper (e.g. in `SfxBank`).
3. `_ghost_button` exists twice (`labor_view.gd`, `secret_shop_view.gd`). Move it to
   `CasinoStyle` or a small UI helper; check whether other "invisible button"
   windows (LuckStationView, PackChoiceView, …) have the same pattern under a
   different name.

**DONE (2026-12-07):** `RoundEngine` now holds the shared pure rules as statics
(`remap_breakdown_to_slots`, `equal_face_values`, `is_high_dice_hand`,
`discarded_essence_ids`, `discard_souls`) and the constants (`HAND_SIZE`,
`MONEY_PER_*`, `NO_HAND_DICE`); `scene_root` reads them. `GameRun.pool_material_faces`
replaces both `_pool_material_faces`. `SfxBank.render` is the one audio renderer,
`CasinoStyle.ghost_button` the one invisible button (the other windows build theirs
differently). Also `ChipTrayView._pocket_len` → `POCKET_LEN`. Left on purpose:
`rarity_name` in `Engraving`/`Essence` (different enums) and the 11-line flash
`_process` in `BossDieView`/`DealDeskView`.

Near-duplicates are found by hand during Wave 5 (things to look for: rect/pixel
conversions `*_px`/`*_rect`, material builders (lacquer, steel, brass) in the
`*_body`/`*_dress` scripts, "light edge"/LED-strip builders, carry-arc helpers,
hard-settle patterns). Collect them in a list here first, then merge them by
theme in one wave each.

## Wave 5: Manual pass file by file

Per file, check:
- [ ] functions with no callers that the scanner misses (shared names); quick
      check: open the file, `grep -rn "\.name("` for every public function
- [ ] commented-out code, `if false:`, leftover `print`/debug code
- [ ] comments that only tell history ("ist gestorben", "seit dem …", "davor …")
      → cut or turn into a one-line rule (comment rule in CLAUDE.md)
- [ ] unused parameters/locals (Godot warnings: run the import once and read the
      `UNUSED_*` warnings)
- [ ] branches for states that can no longer happen (flags that are always
      true/false, e.g. after removed features)
- [ ] near-duplicates → note them in the Wave 4 list

Order (dependency direction, small to large; tick off when done):

**data/** big_number, boss_stamp, card_pack, charm, combo_part, deal_clause,
dice_pack, die_definition, die_material, engraving, essence, module_pack, pack,
rune, stamp_net

**core/** charm_effects, combo_part_effects, dice_offer, dice_scoring,
essence_effects, etching_effects, face_value, game_run (4,168 lines, split into
sections), game_settings, labor, luck_die, material_effects, pack_choice,
round_engine, round_log, rune_effects, score_breakdown, series_resolver,
shop_stock, side_bet, slot_machine*, slot_prize* (*Wave 2)

**dice/** dice_audio, dice_controller, dice_tray_view, die_builder,
die_face_display, floating_die, rune_textures, stasis_emitter

**table/** (65 files) start with the biggest: table_screen (3,980), lift_shaft_view,
labor_body, vitrine_view*, jukebox_view, shelf_stack_view, camera_rig,
combo_chip_view, card_pack_view, secret_shop_body, data_cell_view, hub_view,
drum_view, then the rest alphabetically

**ui/** (44 files) workshop_view (3,009), pack_choice_view, shop_controller,
slot_bank_view*, deal_desk_view, side_bet_panel, press_net_view, pack_drawer_view,
then the rest alphabetically

**Progress:** `data/` and `core/` done 2026-12-07 (history comments trimmed; the
dead "Magazin full" fizzle path removed from GameRun, SideBet, shop views and
scene_root; the always-true charm feature gate removed). `pack.gd`, `stamp_net.gd`
and `series_resolver.gd` were being edited and are not yet looked at. Found, not
fixed: `GameRun._roll_dice_choice` ignores its `rng` (dice-pack contents use the
global random state).
`dice/` done 2026-12-07: the floating queue tray (`dice_queue_tray.tscn`) was only
built by tests, so `DiceTrayView` lost its `seated` switch, bobbing and staging
(`slot_staged`, `set_slot_staged`, `stage_entering`); the dead face pick
(`FloatingDie.pick`, `DieFaceDisplay.pick_face`/`edge_distance`, `test_die_pick.gd`)
and `SELECT_NUMBER_COLOR` are gone.
`table/` done 2026-12-07: the dead queue-pit API (`PIT_QUEUE0`, `QUEUE_PIT_COUNT`,
`queue_pit`; slots 10-15 are free), five unused parameters and the dated notes on free
pit slots are gone. The many test-only getters are state probes of their tests and stay;
`HubView.set_reroll` has no caller yet (reroll work in progress). `MagazinTrayDress._wedge`
is only used by two old tools and waits for Wave 6.
`ui/` done 2026-12-07: `BlockSummaryView.pick_row`, `PressNetView.fit_font_size` and the
never-read `catalyst_id`/`net` parameters of `PackDrawerView.tint_of`/`card_shade` are gone;
dated player-decision notes were cut from the comments. `lexikon.gd` and
`round_hero_view.gd` were being edited and are not yet looked at.

`scene_root.gd` and the skipped files done 2026-12-07: no unreachable functions in
`scene_root.gd`; removed the write-only `_podium_place_px` and `_transfer_struck`, two
unused `index` parameters, and the dated decision notes in its comments (the dice-stage
header no longer describes the dead queue). `Pack.press_sort` (an alias of
`engraving_category`) is gone; history notes trimmed in `pack.gd`, `stamp_net.gd` and
`series_resolver.gd`. The new operator work in those files was left uncommitted.

**scene_root.gd** (20,492 lines) last, region by region (`#region`): it calls
everything, so it is the last place left after the other files have been cleaned.
Work in sections of about 2,000 lines, one commit per section, boot after each one.

## Wave 6: tools/, docs/, CLAUDE.md

- `tools/*.gd` probes: try to parse each one (`--check-only --script`) with
  `--quit-after`. Delete probes that no longer parse or that cover dead features
  (Wave 2), along with the probe-only symbols from Wave 1.
- `tools/*.py` Blender scripts: keep the exporters behind models that are in use;
  move variant drafts whose winner was chosen long ago to `tools/archive/` or
  delete them (the images are in `E:/Generated Images`).
- `docs/plan_*.md`: move finished plans to `docs/archive/`; references in
  CLAUDE.md stay valid if the path is updated.
- CLAUDE.md files (root and folders): shorten "… ist Geschichte" passages; after
  the code cleanup, much of the history text has nothing to explain any more.

**Progress (2026-12-07):** all 60 `tools/*.gd` probes parse (`--check-only`). Deleted
(player: "Delete"): 15 Godot draft and dead-feature probes (tray, powerbank, table-shape
and luck-die variants, the Klingen-Rack and the Wett-Attrappe), 37 Blender scripts no
live exporter imports (the `*_variants.py` drafts, `blender_hardware.py` with the unused
`card_socket.glb`, `blender_card_box_export.py`, `poker_tabletop.py`, `table_blockout.py`,
`make_pit_bay.py`), and `MagazinTrayDress._wedge`. Kept: the live exporters and what they
import. CLAUDE.md mentions of deleted drafts stay as history notes; git history and
`E:/Generated Images` keep the record. Still open: moving finished `docs/plan_*.md`
to `docs/archive/` and shortening CLAUDE.md history passages, both waiting until the
CLAUDE.md files have no uncommitted edits.

**docs/ and CLAUDE.md (2026-12-07):** 50 finished or superseded plans moved to
`docs/archive/`, every reference updated; five plans with open work stay in `docs/`
(this one, `plan_balance_simulator`, `plan_tisch_noir`, `plan_bloecke_neuwurf`,
`plan_charm_disketten`). The CLAUDE.md files lost about 60 KB (803 → 742 KB): the dead
Vitrine paragraphs, the TURM layout and its wave measurements, the ESD bag, the pack
store and in the root the closed chamber, Layout C, the Ladung and the pins-only chip.
Further shortening is possible, but the remaining history is mixed with live rules and
needs reading paragraph by paragraph.

## Done when

- `tools/dead_code_scan.py` finds 0 dead symbols, every remaining test-only symbol
  has been decided on purpose, and there are no exact duplicates.
- The suite is green, the game boots, and line counts before/after are recorded here.
