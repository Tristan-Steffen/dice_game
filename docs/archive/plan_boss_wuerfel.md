# Plan: Der BOSS-WÜRFEL — die Deals gießen die Prämie

Spieler-Entscheid 2026-12-01. Löst die HITZE ab (`docs/archive/plan_hitze.md` ist damit in
Regel und Ansicht Geschichte; Block, Blind-Kurve, Laufwerte und die Runden-Leiter
bleiben). Der Entwurf „Hitze-Markt“ (Verkaufen/Halten/Kaufen) ist verworfen.

## Warum

Die Hitze war ein Wert, der nur nützt: der heißeste Deal war ein Selbstläufer, sie
drosselte dem schwachen Build die Energie und bestrafte den Neuwurf doppelt. Ohne sie
wären die Deals aber wieder folgenlos. Darum bekommt jeder Deal eine Folge, die man
SIEHT und die bis zum Boss liegen bleibt: eine SEITE des Würfels, den der Boss zahlt.

## Regel

- **Block = 6 Runden, die sechste die Boss-Runde** — unverändert.
- **Zu Blockbeginn liegt ein ROHWÜRFEL aus** (`GameRun.boss_die`): sechs leere Seiten,
  keine Seele. Er ist die Boss-Prämie dieses Blocks.
- **Runde 1–5: drei Deals in drei RISIKO-STUFEN**, von links Standard, Risiko, Knebel
  (`DealClause.Tier.ONE`/`TWO`/`THREE`): je ein Bonus und ein Malus derselben Stufe,
  Ziehregeln wie heute (`_draw_clause`). Das WERBEGESCHENK bleibt (der mittlere Deal
  verliert mit `treat_chance()` seinen Malus).
- **Jeder Deal trägt eine SEITE.** Die Karte zeigt sie offen. Mit der Unterschrift ist
  sie auf den Rohwürfel geprägt — sofort, ganz, endgültig. Deal k des Blocks prägt
  Seite k.
- **Was eine Seite ist** (Tabelle `FACE_RECIPES`, vorläufig):

  | Stufe | Augen | Material | Rune |
  |---|---|---|---|
  | Standard | 1–6 im Rahmen | 25 % | — |
  | Risiko | 1–6 im Rahmen | immer | 25 % |
  | Knebel | 1–6 im Rahmen | immer, veredelt | 50 % |

  „Im Rahmen“ = wie jeder Laden-Würfel über `DiceOffer.tier_face_factor(progress_tier())`
  gehoben. Die drei Seiten einer Auslage tragen drei VERSCHIEDENE Kombinationsziffern
  (Wert % 10). Material und Rune fallen mit den Gewichten der Prägenetze
  (`Engraving.weight_of`).
- **Kein Selbstläufer**: die Knebel-Seite ist die reichste, kostet aber den härtesten
  Malus JETZT — und welche Ziffer, welches Material, welche Rune man will, hängt am
  Build. Eine Standard-6 kann mehr wert sein als eine veredelte 2.
- **Boss-Runde**: drei Boss-Konditionen wie heute (nur Malus). Jede trägt die SECHSTE
  Seite (wie eine Risiko-Seite gewürfelt) und eine SEELE: drei verschiedene, garantiert
  (`DiceOffer.roll_essence(owned, true, true)`, Unikat- und Geheim-Regeln wie dort).
  Die Wahl ist: welcher Kampf für welche Seele.
- **Bestanden**: `grant_stress_reward` legt den fertigen Würfel über `stash_die(die, 0)`
  nach `pending_dice` — der ZWANG und die Prämien-Zeremonie bleiben, wie sie sind.
  Das Gütesiegel veredelt eine Material-Seite, falls keine veredelt ist. Projektor und
  Labor unverändert. Danach liegt der Rohwürfel des nächsten Blocks aus.
- **Die Hitze stirbt ganz**: der Überladungs-Rahmen ist wieder fest
  `OVERCHARGE_STAGES` 5 ab Runde 1, ein Fumble kostet nur die Hand, nichts halbiert,
  keine Quelle schenkt Stufen. Überladungs-Wetten, Füllhorn und Platinenauftrag
  messen wieder am festen Rahmen.
- Buchung vor dem Licht: `GameRun` prägt, die Ansicht zeigt.

## GameRun (core/)

- Weg: `heat`, `heat_changed`, `round_heat`, `heat_sources`, `heat_fumble_paid`,
  `gain_heat`, `claim_overcharge_heat`, `HEAT_*`, `HEAT_RECIPES`, `HEAT_SOURCE_*`,
  `offer_level_for`, `offer_heat_delta_for`, `CARD_LEVEL`, `CARD_HEAT_DELTA`,
  `PICK_*`/`_pick_of`, `reward_die_count`, `reward_die_tier`; der Hitze-Abzug in
  `note_fumble`; `overcharge_frame()` liefert `OVERCHARGE_STAGES`;
  `side_bet_context()` reicht den festen Rahmen.
  Die Klauseln Hitzewarnung und Hitzestau (`DealClause.HEAT_WARNING`/`HEAT_BUILDUP`)
  heißen nur so und bleiben.
- Neu: `boss_die: DieDefinition` (Rohling, `display_name` „Boss-Würfel“),
  `boss_die_stamped: Array[bool]` (sechs), Signal `boss_die_changed(face)`.
  `_new_boss_die()` in `new_run` und in `grant_stress_reward` nach dem Hinterlegen.
- Karte: `CARD_TIER` (ONE/TWO/THREE, bei Boss-Karten BOSS), `CARD_FACE`
  `{value, material, doped, rune}`, `CARD_SOUL` (nur Boss-Karten), dazu wie bisher
  `CARD_BONUS`/`CARD_MALUS`/`CARD_BOSS`/`CARD_TREAT`.
- `roll_route_offers()`: je Platz `_draw_card(tier, treat)` (ein Bonus, ein Malus der
  Stufe) und `_roll_card_face(tier, taken_digits)`; `_roll_boss_offers()` hängt je
  Karte Seite und Seele an (drei verschiedene Seelen, sonst Rückfall auf Wiederholung).
- `take_route(index)`: `_stamp_boss_face(next_boss_face(), card[CARD_FACE])` über die
  Schreibwege des Würfels (`faces[i]`, `set_face_material`, `dope`, `set_rune`), bei
  Boss-Karten dazu `essence_id`; dann `sign_clauses`. `block_log[runde]` =
  `{tier, face}`.
- `grant_stress_reward()` liefert weiter `Array[DieDefinition]` (ein Eintrag), damit
  scene_root unberührt bleibt. Eine ungeprägte Seite (kann nur ein Test erzeugen)
  bekommt eine Standard-Seite.
- Ansichtsdaten: `route_view_state()` je Karte `tier`, `face`, `soul`
  (`{id, name, rarity}`), `face_index`; `boss_die_state()` =
  `{faces: [{value, material, doped, rune, stamped}], next, soul}`;
  `block_strip_state()` ohne Hitze-Felder, je Stop `tier` statt `heat`/`pick`.
- `blind_after_offer` bleibt.

## Ansicht (ui/)

- **Deal-Karte** (`RouteChoiceView`): Kopf = Stufenname in `CasinoStyle.contract_tier_color`;
  links die SEITE als echte Würfelseite (`FaceCardView.face_texture(material, level)`,
  Ziffer in der Würfel-Schrift, Runen-Zeichen darüber, veredelt mit der Marke der
  Netze), darunter eine Zeile „Seite 3 · Rubin · Nachglühen“; rechts Bonus grün und
  Malus rot wie heute, am Fuß die Blind-Zeile. Boss-Karte: dazu die Seele als
  Element-Kachel (`DieCardView`-Baustein) mit Name und Seltenheit.
- **Hub-Startseite, Ansicht RUNDE**: wo die runde Hitze-Anzeige stand, steht der
  BOSS-WÜRFEL als Netz (`BossDieView`, ui/, auf `DieNetView`): geprägte Seiten voll,
  leere gestrichelt, die Seite dieser Runde hervorgehoben, darunter „3 / 6 geprägt“
  und die Seele, sobald sie feststeht. Eine überfahrene Zelle spricht über die
  Seiten-Auskunft (`FaceCardView`), wo der Hub schon Hover kennt — sonst eine Zeile.
- **Runden-Leiter** (`BlockStripView`): eine geschaffte Runde zündet in der Farbe
  ihrer Deal-Stufe statt ihrer Hitze.
- Weg: `HeatGaugeView`, `HeatStyle` (die Boss-Farbe zieht nach `CasinoStyle`), die
  Kachel „Hitze“ der Laufwerte, die Proben `tools/godot_heat_probe.gd` und
  `tools/godot_hub_gauge_probe.gd`.
- Der Würfel-KÖRPER erscheint erst mit der Prämie im Ausgabefach — das Netz am Hub
  ist Anzeige, kein zweiter Körper.

## scene_root

- `_on_round_complete` ruft `claim_overcharge_heat` nicht mehr.
- Nach der Unterschrift fährt ein Komet von der Grube in den Hub, und die neue Zelle
  des Netzes blitzt bei seiner Ankunft (reine Anzeige, an der Lauf-Instanz bewacht).
  Fehlt eine passende Ader, blitzt nur die Zelle.
- Danach einmal kopflos booten.

## Tests

- `test/unit/test_heat.gd` fällt; neu `test/unit/test_boss_die.gd`: Rohling zu Lauf-
  und Blockbeginn; Auslage (drei Stufen, drei verschiedene Ziffern, Seiten nach
  `FACE_RECIPES` über viele Würfe); Unterschrift prägt genau die gezeigte Seite auf
  die nächste freie; Boss-Karten mit drei verschiedenen Seelen; Prämie = der geprägte
  Würfel samt Seele in `pending_dice`; neuer Rohling danach; fester Rahmen 5; ein
  Fumble ändert nichts am Würfel; kopfloser Lauf über drei Blöcke.
- `test_route_choice_view.gd`, `test_block_strip_view.gd`, `test_hub_tier_feature.gd`,
  `test_game_run.gd`, `test_progress_tier.gd`, `test_overcharge.gd`,
  `test_combo_parts.gd`: Hitze-Bezüge heraus bzw. auf Stufe und Seite umgestellt.
- Neu `test/integration/test_boss_die_view.gd`.

## Doku

Der Punkt „Die HITZE“ in der Wurzel-`CLAUDE.md` wird „Der BOSS-WÜRFEL“; die Absätze
in `scripts/core/CLAUDE.md` und `scripts/ui/CLAUDE.md` ebenso; der Überladungs-Satz
dort stimmt wieder („frame is 5 from round 1“).
Probe: `tools/godot_boss_die_probe.gd` → `E:/Generated Images/Fumble/boss_wuerfel_2026-12-01/`.

## Aufwand

Eine echte Welle (GameRun, drei Ansichten, Hub, scene_root, acht Testskripte, Doku):
Opus-Agent mit diesem Plan. Lauf-Regeln im Brief: `-gselect` auf dem Skript in Arbeit,
die Suite EINMAL am Ende, jeder Godot-Lauf im Vordergrund mit `--quit-after` und
`timeout`, kein `run_in_background`, `--import` einmal nach den neuen Klassen.

## OFFEN

- ZWEITER Würfel für einen Block aus lauter harten Deals (etwa ab 7 von 10
  Stufen-Punkten ein Abguß ohne Unikat-Seele).
- Balance von `FACE_RECIPES`; ob Knebel auch die Augen heben soll.
- Der Rohwürfel als KÖRPER auf dem Tisch, der Seite um Seite sichtbar wächst.
- Welche physische Seite ein Deal prägt (Gegenseiten zählen für Kehrseite und
  Röntgenlicht) — heute schlicht der Reihe nach.
- Ersatz für die Laufwert-Kachel „Hitze“.

## Umgesetzt am 2026-12-01

Abweichungen vom Plan:

- Der Rohling entsteht schon in `GameRun._init` (`_new_boss_die`), damit auch ein nacktes
  `GameRun.new()` einen hat; `new_run` braucht keinen eigenen Aufruf.
- Auch die drei Boss-Karten tragen drei verschiedene Kombinationsziffern.
- `_finished_boss_die` gibt einem Würfel ohne Seele (nur ein Test kann das erzeugen) eine
  garantierte Seele über `DiceOffer.roll_essence(owned, true, true)`.
- Die Zell-Auskunft des Netzes am Hub ist eine Zeile in `BossDieView` (`hint_for`:
  Augen plus `DieNetView.hint_for`), keine `FaceCardView` - der Hub hat keine Fläche dafür.
- Der Komet fährt über die schon gelegte Grube→Hub-Ader (`pit_hub_strip`); neu ist nur
  `TableScreen.boss_face_comet`, das ihren Pfad pulst. Fehlt sie, blitzt nur die Zelle.
- Die Auskunfts-Karte der Ansicht WERTE erklärt jetzt den Boss-Würfel; die Kachel
  „Hitze“ ist ersatzlos fort (OFFEN bleibt ihr Ersatz).
- Die Farben der Deal-Anzeigen (Text, gedämpft, Bonus, Malus, Boss, Ampel) stehen in
  `CasinoStyle` (`DEAL_*`, `BOSS_COLOR`, `MARGIN_COLORS`/`margin_color`).
- Ein Werbegeschenk behält den Stufennamen seines Platzes im Kopf; nur der Malus fehlt.
- `block_strip_state` verliert auch `overcharge_cap`/`overcharge_cleared`/`reward_dice`
  (nur die Hitze-Anzeige las sie) und trägt `boss_stamped`.
- Die Sichtprobe `tools/godot_boss_die_probe.gd` ist nicht geschrieben (optional).

## Nachtrag 2026-12-01: der Lohn ist ALLEIN die Seite

Spieler-Entscheid: ein Deal zahlt nichts außer seiner Würfelseite. `_draw_card` zieht
keinen Bonus mehr (Karte = ein Malus der Stufe + Seite; das Werbegeschenk ist die
Seite ohne Malus). Die Bonus-Klauseln bleiben im Katalog, liegen aber nie aus; der
Winkeladvokat liegt nicht mehr im Angebot (`Charm.FEATURE_DEAL_BONUS`).
OFFEN: Bonus-Klauseln und Winkeladvokat ganz streichen oder anderswo verwenden.

## Nachtrag 2026-12-01: Bonus-Klauseln und Winkeladvokat gelöscht

Spieler-Entscheid: alles, was nur noch die nie ausliegenden Bonus-Klauseln speisten, ist fort.

- `DealClause`: die 43 Bonus-Klauseln (ids, Fabriken, `all()`, Texte), `_bonus`, `Kind`,
  `Scope.BLOCK` (einziger Träger war der Stammkunde), `TAG_SERIES`, der Faktor von
  `text_for`. `ids_for(tier)` hat nur noch die Stufe.
- `Charm.SHYSTER` (Winkeladvokat) samt Seltenheit, `FEATURE_DEAL_BONUS` und
  `assets/models/shyster*`; der Charm-Katalog zählt 147.
- `GameRun`: `deal_bonus_factor`, `CARD_BONUS` (und die Liste `"bonus"` in
  `route_view_state`), `deposit_energy`, `temp_luck`/`TEMP_LUCK_CLAUSES`, `free_flips_*`,
  `note_shop_flip`, `shop_guaranteed_legendaries`, `free_charm_pending`/`charm_is_free`,
  `golden_handshake_*`, `deal_unused_die_bonus`, `clause_face_growth`, `deal_anchor_active`,
  `farkle_consolation`, `hand_wage`, `exchange_income`, `interest_income`,
  `gold_vein_income`, `energy_per_stage`, `instant_clause_energy`, `side_bet_reinsured`
  samt `last_side_bet_refund`/`_refund_side_bet` und `SideBet.paid_*`,
  `_stamp_clause_parts`, `packs_opened_this_round`, `_free_hand_bonus`,
  `UNLIMITED_PRESSES`, `UNLIMITED_OVERCHARGE_STAGES`, `CALIBRATION_FACTOR`,
  `SHOP_DISCOUNT_FACTOR`, `REGULAR_CUSTOMER_FACTOR` und die Klausel-Geldkonstanten;
  `instant_blind_factor` ohne `boost`, `_draw_clause(tier)` ohne Tabu-Tags.
- Mit ihnen gestorben: Freie Hand (`PackChoice.free_bonus`), Kaltverfestigung
  (`DiceScoring.CTX_CLAUSE_GROWTH`, `clause_growth` in `MaterialEffects`/`ScoreBreakdown`),
  Klausel-Stempel der Module (`ComboPart.weight_bonus`/`overtime`), die Ankerklausel und
  der Goldene Handschlag in scene_root, die Rückversicherungs-Zeile der Auszahlung, die
  Sofort-Energie-Salve der Unterschrift, `DealTokenRow.BONUS_COLOR`/`BLOCK_DIA_U`,
  `CasinoStyle.DEAL_BONUS`, das Lexikon-Wort „Bonusklausel“.
- Behalten, weil anderes sie speist: `claim_spotlight` (Charm Rampenlicht),
  `storage_rows` (Powerbanks), `side_bet_payout_factor` (fest 1,0, die Wett-Rechnung liest
  ihn), `shop_soul_rule` (Seelenlos), `max_overcharge_stages` (Stufendeckel),
  `money_gain_factor` (Blackout), `press_limit` (Werkstattsperre), `LUCK_CLAUSES`
  (Unglückszahl, Pechvogel-Pakt), `Charm.pick_weighted(…, rarity_factors)`.
- Körper mit neutralem Zustand: die Steckbrücke FREIE HAND der Glücks-Station
  (`LuckStationBody`/`LuckStationView.bonus_text`) bekommt aus `luck_station_state()` fest
  `free_bonus` 0.
