# scripts/core/ — pure Logik ohne Nodes: Wertung, Effekte, `GameRun`, Simulator

`core/` kennt nur sich selbst und `data/`. Zahlen stehen in den genannten Konstanten; hier stehen die Regeln.

## Klassen
- `GameRun`: der ganze Laufzustand (Geld, Energie, `POOL_SIZE` Würfel in `owned_pool`, Charms, Stempel in `owned_packs`, Module, Wetten, die Etappe `stage`, Topf `pot`, Expansions `rig`) und JEDE Buchung. Views ändern nur über seine Methoden, er meldet über Signale.
- `DiceScoring`: Erkennung und Wertung. `CharmEffects`, `MaterialEffects`, `EssenceEffects`, `ComboPartEffects`: die Wirkungen, statisch und über die id verteilt. `EtchingEffects` hält nur `MIN_FACE_VALUE`.
- `ScoreBreakdown`: dieselbe Wertung als Schrittliste für die Zähl-Zeremonie. `RoundLog`: die Chronik der Etappe; `flatten` macht daraus einen Schritt je Auslösung, jeder mit eigenen After-Ständen, damit der Rückblick auch rückwärts springen kann.
- `CardStamping`: die EINE Buchung eines Stempels oder einer Essenz auf Würfel.
- `PackChoice`: ein geöffnetes Paket. `PackFit`: was seine Optionen für diesen Lauf bedeuten (nur gelesen). `DiceOffer`: alle Essenz-Würfe (`roll_essence`, `roll_soul_cards`, `bet_soul_rarity`). `ShopStock`: das Regal der Theke. `SideBet`: eine Nebenwette.
- `Pot`: der Topf, er hält allein die BEUTE. `PotPrize`: ein Stück Beute (Beträge, Namen, Ladenpreis, was Platz hat). `ExpansionRig`: die Regeln der Expansions und Patches, rein, ohne `GameRun`.
- `Stage`: EINE Etappe rein, ohne `GameRun` (Balken, Kosten, Level, Ziel, Chancen, Belege). `StageRewards`: würfelt, was sie auslegt und zahlt (Arten der Mitte, Stücke voller Abschnitte, die geparkte Balken-Regel samt Biß-Filter).
- `RunOffer`: würfelt das Angebot nach einer Etappe, bucht nichts. `Prestige`: der dauerhafte Stand zwischen den Läufen samt Datei (Version 2: gezahlte Beträge `paid`, Wege, Wahlen samt Ersatz `spare`, Zusagen; eine Datei von Version 1 wird beim Lesen erstattet). Er ist AUSGESCHALTET (`Prestige.ENABLED`, static var, `false`; Tests schalten ein und stellen zurück): der Lauf bekommt daraus nur Startkosten und Startsatz (alle vier frei), `book_run` zahlt und würfelt nichts, schreibt aber Bestwert, geöffnete Stufe, Laufzahl und `way_stats` (je Ausbau, in wie vielen Läufen er auslag und gekauft wurde; auch mit Prestige); Punkte, Aufwertungen, Wege und offene Wahlen der Datei bleiben unberührt, auch beim Löschen des Fortschritts (`SHOWN_FIELDS`). Test `test_prestige_off`. `RunChoices` würfelt die Wahlen, `UsageMeter` mißt je gewerteter Hand den Anteil jedes Dings mit offenem Weg: dieselbe Hand ohne es noch einmal gewertet; beide ruhen ohne Prestige.
- `RoundEngine`: eine Etappe ohne Tisch. `FaceValue`: Darstellung großer Augenzahlen. `GameSettings`: Lautstärken, Vollbild, Tempo und Jukebox in `user://settings.cfg`.

## Grundregeln von GameRun
- Ungültig heißt: nichts gebucht (leeres Dictionary, `null`, `false` oder −1 zurück). Jede Buchung ist atomar und liegt VOR dem Licht.
- Der AUSBAU eines Charms (`install_way`) ersetzt das Exemplar am selben Platz des Docks, auch am vollen; er braucht einen eigenen unausgebauten Charm (`way_target`), Verkaufswerte addieren sich, der Zustand des Exemplars geht mit.
- Jede Änderung an einem Pool-Würfel meldet sich über das EINE Signal `pool_changed` (von außen `note_pool_changed()`); `scene_root._on_pool_changed` ist der eine Auffrisch-Weg. Nie eine einzelne Ansicht flicken, sonst zeigen Vorrat und Bank verschiedene Würfel.
- Trays, Grube und Bank halten DIESELBE Instanz wie `owned_pool[i]`: Inhalt wird in die Instanz geschrieben, nie die Instanz ersetzt. An `get_instance_id()` hängen der Phosphor-Speicher. Wer einen Würfel nur vorführt, ruft vorher `instantiate()`.
- `add_money` ist der EINE Weg für Einnahmen (Overflow prüft dort den Wraparound). Kaufen darf, wer `can_afford(price)`: mit Overflow bis `-credit_limit()`. Gebühren und Abzüge bleiben auf vorhandenes Geld geklemmt.
- Die Ladenstufe `shop_tier()` = 1 + `SHOP_TIERS_PER_STAGE` je gewonnener Etappe; daran hängen Sonderposten und die halbe Nachschub-Gebühr (`TIER_CHEAP_FLIP`, `SHOP_SPECIAL_CHANCE`, ungemessen).
- SELTENHEIT der Ware: `shop_odds(from)` sind die Anteile der Chancentafel (volle Balken rechts); jedes Paket und jeder Charm würfelt danach unter den Seltenheiten, die es für ihn gibt (`Pack.pick_rarity`, `ShopStock.pick_charm`), Charms und Essenz-Pakete des Schwarzmarkts ab `SECRET_FROM`. PREIS: `ShopStock.tag_price` legt ihn am Exemplar fest, ± `PRICE_SPREAD` um die Tabelle; der Schwarzmarkt in `_vary_offer`.
- `charm_ids()` löst Totems auf ihr Vorbild auf; wer einen Charm am Dock ANZEIGT, rechnet die Position über `charm_slots()` um.

## Vorrat und Blöcke (docs/plan_etappe_drei_balken.md)
- Sitz i gehört Block i / `BLOCK_SIZE`; `BLOCK_COUNT` Blöcke, jeder mit `USES_PER_BLOCK` Einsätzen je Etappe (`block_uses`, `uses_left(k)`, zusammen `hands_left()`). Der Spieler wählt den Block jeder Hand (`choose_block`); er bleibt gewählt, solange er Einsätze hat (`chosen_block`, sonst −1), und steht ab dem ersten Wurf fest (`hand_open`).
- `swap_pool(a, b)` tauscht nur INNERHALB eines Blocks und meldet EIN `pool_changed`. Getauscht werden die Instanzen, der Würfelzustand reist mit. Spielen ändert die Ordnung nie.
- Der erste Wurf wirft den ganzen Block, ein Neuwurf die ungehaltenen Würfel DESSELBEN Blocks, beliebig oft. Erst am Hand-Ende (Nehmen oder Fumble) geht der Block in die Ablage.
- Ein Block darf kleiner als sechs sein: die Plätze werden gepolstert, erkannt wird nur, was liegt.
- Seinen Einsatz behält der Block der ersten genommenen Hand der Etappe mit dem Bumerang (`boomerang_used`) und jeder, dessen Hand einen Seitenbalken füllt, mit dem Perpetuum mobile (`_refund_by`, abgelesen an einer Kopie der Etappe, Beleg `refunded_by`).
- Tests: `test/unit/test_blocks.gd`, `test/unit/test_round_engine.gd`.

## Erkennung und Hand-Wahl
- `best_hand` geht `HAND_PRIORITY` von oben durch und nimmt die ERSTE zutreffende, nicht gedrosselte Kategorie. Es gibt KEINEN Punktvergleich. Ohne Treffer ist es `NO_HAND` mit 0 Punkten.
- Kombinationsziffer ist Wert % 10 (`_digit`); für die Punkte zählt der volle Wert.
- Straßen laufen auf dem Ziffernring 0–9 mit beliebigem Start und Umlauf. Die Zahnlücke (`CharmEffects.straight_gap_allowed`) erlaubt genau ein Loch, ein volles Fenster gewinnt. Darum reist `charm_ids` durch die ganze Erkennung.
- Der Joker (Polarlicht; `wild_slot`, `wild_value`) nimmt den HÖCHSTEN Wert von `WILD_MAX` (10 = Ziffer 0) bis 1, der die Kategorie trägt. Er gilt nur in der Erkennung und erst hinter dem Paritätsfilter, denn der urteilt über die aufgedruckte Zahl.
- Parität (`CTX_PARITY`) filtert VOR der Erkennung (`legal_indices`); keine Essenz und kein Charm hebt sie auf, auch nicht Krypton oder Vollzähler. Die Indizes danach müssen auf echte Plätze zurückgerechnet sein, sonst feuern Materialien am falschen Würfel.
- Drossel (`CTX_THROTTLED`): die Kategorie wertet nicht, die Hand rutscht auf die nächste.
- `participating` (Kombination) ist nicht `scored` (gewertet): Vollzähler und Nebenschluss (`CTX_SHUNTED`) weiten `scored` auf alle legalen Würfel, Krypton nimmt sich selbst dazu. Geweitet wird auf einer KOPIE, sonst wächst `participating` mit. Kombinations-Charms lesen `participating`.
- `scene_root._hand_slots` und `RoundEngine._hand_slots` nehmen dieselben Würfel auch ungewählt auf; wer die eine ändert, ändert die andere.

## Fumble-Regel
- `DiceScoring.is_strictly_better` fragt `options_beat` auf `hand_options` (alle zutreffenden, ungedrosselten Kategorien, ranghöchste zuerst; Eintrag 0 ist `best_hand`).
- Ein Neuwurf ist SICHER, wenn die ranghöchste Kombination der neuen Lage höher steht (dafür zählt auch eine GEDROSSELTE, `lying_rank`; eine ungedrosselte nur, wenn die Lage mehr als 0 Punkte wertet), oder wenn die Lage mehr als 0 Punkte wertet und vorher nichts Wertbares lag oder ihr `top_score` größer ist als der alte — auch durch eine tiefere Kombination. Sonst Fumble. Gleichstand ist ein Fumble.
- Verglichen wird über ALLE liegenden Würfel, die alte Lage mit ihrem eigenen `old_ctx` (in `scene_root` die Schnappschüsse `pre_reroll_values` usw.). Wer einen Würfel-Schlüssel in den ctx nimmt, schnappt ihn dort mit.
- Verzeihen, in dieser Folge: Löschgas, `forgive_fumble()`, dann `resolve_failed_reroll`: Undo, Rollback (stellen den Tisch aus `_throw_snapshot` zurück, kein Fumble für Charms), sonst der echte Fumble. Löschgas nur einmal je HAND, sonst wäre sie unverlierbar. `forgive_fumble` fragt `fumble_shield()`: Freiwurf (`Upgrade.FREE_THROW`, `free_throws_left()` je Etappe), dann Flickenteppich (eine seiner Ladungen; er faßt `patchwork_full()`, am Exemplar steht nur `Charm.spent_charges`, darum ist er beim Kauf voll; ein Totem daneben bringt keine eigenen; gemeistert bringt `_win_stage` eine zurück, Beleg `mended`), und liefert, wer ihn vergab. In jedem Fall bleiben alle Würfel liegen und die Hand läuft weiter (`_resume_hand`): der Fumble ist ungeschehen.
- `book_fumble(volcanic, ctx)` ist die EINE Buchung: `stage_fumbles`, `priced_fumbles`, `_count_fumble` (`farkle_count`, Aschewolke, Nachbrenner, Trostpreis, Narbe), Einsatz des Blocks, Scherbengeld (gemeistert auch je zerstörtem Stück), Beute nach `next_fumble_cost()` = `{n, items}`, der EINEN Quelle für Ankündigung und Buchung (Beleg `cost`): der n-te Fumble der Etappe (n = `priced_fumbles` + 1) zerstört `rig.loot_loss(n)` = n zufällige Stücke Beute, je Sicherungskopie eines weniger, höchstens was ungesichert liegt (`Pot.exposed`: ohne die `loot_safe()` seltensten der Versicherung, bei Gleichstand ist das ältere sicher; `Pot.shatter_loot`, mit `ctx.rng`, Beleg `loot_lost`). Punkte im Balken nimmt er NIE. Danach füllt die Galgenfrist die Balken (Belege `eased`): was sie an der Mitte verdient, ist vor diesem Fumble sicher. Danach das Urteil (`lost`, `win`). Beleg: `{loot_lost, energy, money, cost, eased, lost, win}`. Tests `test_fumble_booking`, `test_fumble_content`.
- Tests: `test/unit/test_dice_scoring.gd`.

## Scoring trigger order, NO exceptions

### Gezeigte Werte
`shown_values` legt zwei Stufen übereinander: Verwandlungs-Kette der Charms (`CharmEffects.transform_value`: 1→2, 2→3, 3→4, 4→5, 5→6, 7 und 9→8, immer die ENDZIFFER, Zehner bleiben; aufsteigend und idempotent) → Essenz-Linse (Wasserstoff). `DiceScoring.shown_value` beantwortet allein „was zeigt dieser Würfel“. `best_hand` und `score_category` bekommen ROHE Werte; auf den rohen läuft auch der Wertwandel. Die Kette steht in `CharmEffects.CONVERTERS`; ein gemeisterter Verwandler schreibt seine Ziffer am Ende von `apply_take_effects` auf die Seite.

### Die Reihenfolge
1. **Kombination**: (`points_for` + Kombi-Wachstum) × `CharmEffects.combo_factor` (Dreifacher Boden, NUR die Basispunkte); Mult = `mult_for` + Wachstum.
2. **Kombi-Module**, Steckplatz für Steckplatz ihrer Reihe (`combo_steps`). Am Meisterschritt des Dreifachen Bodens löst dieser Block (1 und 2) samt den Krit-Modulen `CharmEffects.combo_repeats` weitere Male aus (`combo_repeat_steps`); Zählwerk, Münzprüfer und Stromabnehmer buchen dann ebenso oft (`GameRun.combo_rounds`).
3. **Würfelphase** in `trigger_order`, Würfel für Würfel: Phosphor-Speicher, dann seine Würfel-Trigger, je Trigger alle Seiten-Zündungen und dahinter das Röntgen-Glied.
4. **Krit-Module** (`crit_steps`), jedes Teil ein eigener Schlag.
5. **Statische Charms** strikt in Dock-Reihenfolge, Boni UND Krits an ihrer Position. Darum ist die Ordnung am Dock eine Spielentscheidung.
6. **Krit der Reihe** (`CTX_ROW_CRITS`, Schritt `row_crit_steps`): ein Schlag.
7. **Expansions** (`DiceScoring.rig_hand`): additive Schritte (`hand_steps`), dann die Schluß-Faktoren (`final_steps`).
8. **EINE Rundung** am Schluß: `DiceScoring.merge_points` = `ceil(Basis × max(1, Mult) × Schluß-Faktor)`, Basis nie unter 0.

PUNKTE sind überall `float` (Wertung, BASIS und MULT samt Schritt-Ständen und Vorschau, Dreifacher Boden, Punkte in Balken, `stage_points`, Hand-Totale): bis ~1,8e308, darüber `INF`, nie NaN, nie `ceili`/`int()` auf Punkte und nie `Vector2`/`Vector3` als Träger (32 Bit, ~3,4e38; `base_and_mult` liefert `PackedFloat64Array`); angezeigt nur über `ScoreBreakdown.format_points` („1.23e45“ ab 1e11, „inf“). Auch die Kosten der Balken sind `float`; Geld und Energie bleiben `int`.

Mult ist durchgehend float; Krits werden nur mit `is_equal_approx` verglichen.

### Eine Seiten-Zündung, Schritt für Schritt
1. Augen samt Essenz-Zuschlägen
2. Material additiv
3. Essenz-Mult
4. würfelgebundene Charms additiv, in Dock-Reihenfolge
5. Würfel-Module (`firing_base`, `firing_mult`)
6. Metronom, Stroboskop
7. Material-Krit (Härteofen: zwei Schläge)
8. Essenz-Krit (Manometer: mehrere Schläge)
9. würfelgebundene Charm-Krits
10. Wertwandel der Seite (`mutate_value_once`), dann Miasma (`spread_miasma_once`), dann Radon (`spread_radon_once`)

Der Wandel kommt zuletzt: die Zündung zählt den Wert, mit dem sie begann, die nächste den neuen. Miasma und Radon wirken auf die ganze Hand, also auch auf Würfel, die noch kommen.

### Gespiegelte Läufe
`DiceScoring._base_and_mult`, `ScoreBreakdown.build` und `MaterialEffects.apply_take_effects` laufen DIESELBE Verschachtelung, `plan_activation_money` zählt sie für das Geld nach. Wer eine Stufe ändert, ändert alle, sonst zeigt der Würfel eine andere Zahl als seine Definition. Gemeinsame Quellen: `hand_shape`, `mutate_value_once`, `mutate_link_value_once`, `essence_link_groups`, `die_trigger_count`, `face_trigger_count`. Die Zahl der Auslösungen steht vor der ersten Mutation fest. `test/unit/test_score_breakdown.gd` hält `total` der Schrittliste gegen `score_category`.

### Zählreihe
- `trigger_order` ist die EINE Reihe: die Ansage des Spielers (`CTX_PLAYER_ORDER`) ersetzt den Rang; sonst Kombinationsblöcke nach Größe, dann Ziffer absteigend, im Block Wert absteigend, dann kleinster Platz; dahinter die bloß Mitgewerteten. Nie aus Positionen ableiten; auch `scene_root._line_up_settled_dice` ruft sie. Test: `test/unit/test_player_order.gd`.
- Gleichstände ausdrücklich brechen: `sort_custom` ist nicht stabil.
- `echo_slot` ist der Kopf der Reihe, `tail_slot` ihr Schluß.
- BETRÄGE folgen dem laufenden Wert, jede ZIELWAHL und die Erkennung bleiben an den liegenden gezeigten Werten. „Der höchste/niedrigste Würfel“ heißt immer `CharmEffects.target_die` (Gleichstand: kleinster Platz).

### Auslösungen: genau zwei Achsen
- Zündungen = Würfel-Achse × Seiten-Achse. In sich addiert jede Achse, eine dritte gibt es nicht, einen Deckel auch nicht: nur so kann nichts explodieren.
- Würfel-Achse: der Essenz-Faktor (der EINZIGE Faktor, `activation_factor_of`; bei geborgten Essenzen das Maximum, nie das Produkt) plus Echo-Kammer (Kopf), Rücklicht (Schluß), Sechserpack, `extra_die_triggers` (die Würfel einer Straße mit der ausgebauten Regenbogenforelle, der Gleichschliff am Meisterschritt), die Module Relais, Endstufe, Parallelschaltung und Überstunden (`ComboPartEffects.die_retriggers`) und `EssenceEffects.extra_activations`.
- Seiten-Achse: 1 + Retrigger-Charms (`retrigger_count`, an der Endziffer des VERWANDELTEN Werts) + Quarz (`quartz_activations`, Firnis und Härteofen zählen mit) + weitergegebenes Quarz der Runtime (`rig["passed"]`).
- Jeder Aufrufer reicht ALLE Parameter; ein vergessener fällt still auf seine Vorgabe.
- Das Manometer (`essence_repeat_count`) wiederholt nur, was die ESSENZ tut (Krit, Geld, Wachstum, Glied), nie den Würfel.

### Glieder
Einzige Quelle ist das Röntgenlicht (`essence_link_faces`, `CTX_ESSENCE_LINKS`): je Würfel-Trigger einmal die Gegenseite, hinter dessen Zündungen. Ein Glied bringt eigenen Wert, eigenes Material samt Stufe und die würfelgebundenen Charms samt Krits, aber nie Retrigger, Quarz, Erkennung, Miasma oder Radon.

### Wo ein Charm hingehört
- **würfelgebunden** (`die_charm_base_at`, `die_charm_mult_at`, `die_charm_target_mult_at`, `die_charm_crit_at`): feuert mit seinem Würfel, je Zündung erneut. Der gezählte Wert kommt als `value_override`; Ziel- und Mengenbezüge bleiben an den liegenden Werten.
- **statisch** (`charm_base_bonus_at`, `charm_mult_bonus_at`, `charm_crit_at`): einmal, an seiner Dock-Position; einen zweiten eigenen Schlag gibt `charm_second_crit_at` (Feierabendbier).
- **braucht er, was VORHER gezählt wurde**: ein Akkumulator in beiden Wertungs-Läufen (Muster Metronom); die Charm-Hooks selbst sind zustandslos.
- **schreibt er dauerhaft nach der Hand**: ans Ende von `apply_take_effects` (Muster Gleichrichter), hinter alles Wachsen und Schrumpfen; dort greift kein Schutz.
- **Gebühr**: reitet auf dem Schritt des Charms (`charm_fee_at`) und wird auf das vorhandene Geld geklemmt.
- **nach dem Nehmen**: Midashandschuh (`apply_midas_glove`) und Schutzgeld (`apply_protection_money`: jede gewertete Seite wächst dauerhaft und kostet, solange das Geld reicht; am Meisterschritt zahlt jedes Exemplar einmal je Hand einen Anteil des Geldes, jede Seite wächst um das Quadrat der Zahlung, und `toggle_charm` schaltet es aus und ein, `Charm.switched_off`, ein Totem folgt seinem Vorbild) wirken nach allen übrigen Nehmen-Effekten.
- **Ausbau** (`CharmWay` in data/): die ausgebaute Diskette heißt in `charm_ids()` wie ihre RICHTUNG (`house_joker+crit`), der Zweig des Grundcharms feuert dann nicht. Jede Richtung hat ihren eigenen Zweig neben seinem; wer nur wissen will, WELCHER Charm es ist, fragt `CharmWay.base_of(id)`. Ein Totem kopiert sie mit. Ein Krit daraus schlägt je Hand und Diskette einmal (`die_charm_crit_at(…, first)`). Zahlen nur aus `CharmWay.value`/`more`. Test `test_charm_way` (jede Richtung auf beiden Wertungs-Wegen, nie schwächer als ihr Charm).
- **Etappenende**: ein Fall in `scene_root._play_stage_end_charms` UND in `RoundEngine._book_stage_end_charms`, in Dock-Reihenfolge, die Beträge einmal vorab gerechnet (`stage_end_income_entries`). Zinsgroschen und Goldrausch (nur ohne Fumble in der Etappe, `stage_fumbles`) rechnen auf dem Geld zu Beginn des Kassierens, vor allen Einnahmen des Etappenendes und vor den Chips der Beute; der Notgroschen füllt den laufenden Stand auf.
- **an der Zuteilung**: Überflieger je vollem Balken der Mitte, Jackpotglocke je verdientem legendären Stück (`CharmEffects.bar_income_entries`, gebucht in `_pay_bar_charms`, Beleg `flyer`).
- **Takt**: „erste Hand“ ist `CTX_FIRST_HAND` (`GameRun.first_hand(bar)`: die erste genommene der Etappe und in der Ziel-Etappe die erste an der Mitte; lesen über `DiceScoring.first_hand_in(ctx)`). Der Urlader meint nur die allererste der Etappe (`boot_mutes`): sie ist an jedem Balken 0 wert (`CTX_MUTED`, nur aus `bar_score_ctx`, im Breakdown ein Nach-Schritt ×0), ihr Mult reist als `facts.mult` in `book_hand` und wirkt danach als `CTX_BOOT_MULT`. Was der Lauf je Hand für Charms führt (Ansage der Kristallkugel, Augen der Drehtür, Level, Würfel-Basis der Etappe, ausgespielte Blöcke), liefert `charm_score_ctx()`. „Letzter Einsatz“ ist `CTX_LAST_USE` (`last_use()`: es ist nur noch einer übrig, ein zurückgegebener verschiebt ihn). Hände, Fumbles, Auslösungen, Krits und blanke Würfel zählt jeder Block für sich (`block_mark(MARK_…)`, `CTX_BLOCK_…`), bis zur nächsten Etappe.
- **Ablage**: die Würfel aller Blöcke, die in der Etappe schon gespielt haben, jeder einmal. Liegt ein Würfel zugleich in der Grube, wächst er nur dort (Radioteleskop).

Jeder Krit ist ein eigener Schlag (`crit_steps`), nie ein zusammengefaßtes Produkt: Ozon, Grubengas und Trinkgeldglas zählen einzelne Schläge. Ein Faktor von genau ×1 ist keiner.

### Der ctx
- `CTX_PATHS` (aus `charm_score_ctx()`) trägt die Wege des Laufs: jede Zahl liest `ItemPath.amount(paths, key)`, Hooks ohne ctx bekommen `paths` als LETZTEN Parameter (jeder Aufrufer reicht ihn, auch Vorschau und Nehmen). `CTX_ROW_CRITS` trägt die gekauften Krits der Reihen, `CharmEffects.CTX_PATH_PAID`, was Straßenmusiker und Zinsgroschen im Lauf zahlten. Test `test_path_scoring`.
- Schlüssel sind die `CTX_*`-Konstanten in `DiceScoring` und `CharmEffects`, nie nackte Strings: ein Tippfehler fiele sonst still auf die Vorgabe zurück.
- Würfelgebundene Schlüssel müssen in `scene_root._score_ctx_for_slots` UND `RoundEngine.score_ctx_for` auf die Auswahl umgeschlüsselt werden, sonst urteilt die Vorschau still über falsche Würfel.
- `CTX_PIT_VALUES` (nur im umgeschlüsselten ctx) trägt die gezeigten Augen ALLER liegenden Würfel: Vorreiter und Zwillingsring lesen über `CharmEffects.pit_values` die ganze Grube, nicht die Auswahl. Ganze Würfe (Fumble-Vergleich) kommen ohne ihn aus.
- Die Schrittliste rechnet in Auswahl-Indizes; `RoundEngine.remap_breakdown_to_slots` setzt sie auf echte Plätze zurück. Ein neues Feld mit Würfel-Index gehört dort hinein.

### Expansions in der Wertung
- Das Rig reist als `CTX_RIG` (nur gelesen) samt `CTX_RIG_FACTS` aus `GameRun.rig_score_ctx()`; ohne Expansion fehlt der Schlüssel und die Wertung kostet nichts.
- `rig_hand` rechnet je Hand einmal: weitergegebenes Quarz der Runtime (`ExpansionRig.pass_quartz`: Auslösungen, keine Material-Ids; die Würfel bleiben, nur der Installer kopiert beim Nehmen Quarz I), Shader-Wachstum (gespeichert + laufende Hand, vor der Wertung; Relief liest die gewertete Stufe), weitere Zündungen.
- Weitere Zündungen (Threading, Rekursion, Schleifenzähler) sind eine eigene Gruppe HINTER den Antritten eines Würfels, ohne Glied. Gewürfelt wird beim Nehmen EINMAL (`GameRun.roll_hand_chance` → `CTX_RIG_PLAN`); ohne Plan zählt nur der sichere Teil. Denselben Weg geht der Dominostein, auch ohne Rig (`CharmEffects.roll_domino`, `DiceScoring._domino_hand`).
- Der Fumble-Vergleich rechnet über `safe_ctx`: ohne Expansion-Schritte, Schluß-Faktoren, Plan und die Augen der Drehtür, sonst machte jeder Neuwurf sich selbst sicher.
- `apply_take_effects` und `plan_activation_money` bekommen das `rig` der Schrittliste (auf dieselben Slots umgerechnet, `RoundEngine.remap_rig_info`).
- Tests: `test/unit/test_expansion_scoring.gd`, `test/unit/test_expansion_run.gd`.

## Nehmen: die Buchungsfolge
`RoundEngine.take` zeigt sie ohne Zeremonie, `scene_root` geht denselben Weg in zwei Zügen, denn dort wählt der Spieler den Balken erst nach der Zählung: NEHMEN friert Schritt 1 für alle drei Balken ein (`_takes`, die Anteile in einem eigenen `UsageMeter`) und zählt 2 und 3 am Balken links (`COUNT_BAR`), 4 und 5 folgen mit der Wahl; was die Mitte am Ziel mehr zahlt, kommt dort nach (`RoundEngine.ceremony_money`).
1. Schrittliste bauen und das Zündungs-Geld anheften (`plan_activation_money`, `attach_activation_money`), mit dem Stand VOR jeder Buchung; danach mißt `measure_hand` die Anteile, ohne Lauf oder Zufall zu ändern.
2. `book_combo_scored` (Zählwerk, Schwingkreis, Nachbrenner, Münzprüfer) und `book_part_energy`.
3. Die Beträge der Zeremonie: je Würfel Straßenmusiker und Zündungs-Geld, je Charm Gebühr, Rampenlicht und Trinkgeld.
4. `apply_take_effects` schreibt die Würfel; danach Phosphor, das Rig (`note_take`, samt Installer), verbrannte Energie, Kupfer-Energie, `note_pool_changed`, Geld des Zuges.
5. Block in die Ablage, dann ALS LETZTES `book_hand(points, key, bar, facts)`: Einsatz, Zuteilung samt gewürfelten Stücken und neuen Arten, Urteil.

`TakeReport.money` wird gebucht; `activation_money` und `tip_money` sind dort nur GEMELDET, weil die Zeremonie sie zahlt. Beides zu buchen zahlte doppelt.

## Materialien
- Stufe je Seite in `DieDefinition.levels` (0 ohne Material, sonst 1 bis `DieMaterial.MAX_LEVEL` = 3). `set_face_material(face, id, level)` setzt Material samt Stufe, `raise` hebt um eins. Firnis hebt jedes Material beim Zählen UND Nehmen um eine Stufe (`EssenceEffects.boosted_level`), die Stufe in der Def bleibt; der ctx trägt immer die echte.
- Jede Stufe ist ihre eigene Formel, ohne Mindest- oder Höchstwert (Tabelle in `docs/plan_material_stufen.md`): Rubin +Mult, auf III + Augen; Bernstein Basis 20 + Augen, 10 × Augen, Augen² (float); Gold Geld aus den Ziffern der Augen (Einer, Einer + Zehner, Quersumme; `gold_digits`); Knochen wächst +3, 10 %, 20 %; Glas kritet ×2, ×3, × höchste Ziffer (×1 ist kein Krit) und schrumpft danach 20 %; Kupfer 1/2/3 Energie; Quarz 1/2/3 weitere Seiten-Auslösungen. Ziffern liest jede Zündung am Wert, mit dem sie beginnt. Zahlen: Konstanten in `MaterialEffects`.
- Stütz-Charms legen auf jeder Stufe einen AUFSCHLAG auf ein Material, nie einen Faktor. Der Härteofen verdoppelt nur die Auszahlung der Stufe III (`payoff_repeats`, auch die Auslösungen des Quarz), nie den Schwund.
- Material-Krits fallen in der Würfelphase; die additive Vorschau `mult_bonus` kennt sie darum nicht.
- Tests: `test/unit/test_material_effects.gd`, `test/unit/test_copper.gd`.

- `shielded_loss` (Stickstoff) halbiert jeden Augen-VERLUST der eigenen Seite, mindestens um `LOSS_SHIELD`, nie einen Gewinn, nie was Miasma den Mitwürfeln gibt, nie den Gleichrichter.

## Essenzen
- Eine Essenz gehört dem ganzen Würfel und wirkt, sobald er wertet. Auf Würfel kommt sie nur als Essenz-Karte an der Prägebank.
- Unikate im Besitz (`owned_essence_ids`, Würfel UND Karten, auch wartende) fallen nicht noch einmal. Schwarzmarkt-Essenzen (nicht in `Essence.tradeable()`) zieht nur das Essenz-Paket „Hinterzimmer“.
- `DiceOffer.soul_pack_rarities`: eine Option trägt die Seltenheit des Pakets, zwei höchstens diese; das Hinterzimmer (`CardPack.secret`) würfelt alle drei ab selten.
- Quintessenz borgt NUR BEIM ZÄHLEN, von den gewerteten Würfeln direkt links und rechts in der Zählreihe (mit Alkahest von der ganzen Reihe). `CTX_ESSENCES` trägt die eigenen Essenzen; `DiceScoring.counted_ctx` setzt hinter `hand_shape` die geborgten ein, das Nehmen ruft `effective_sets` mit derselben Reihe (`UNCOPYABLE` bleibt außen vor). Was vorher entscheidet (Erkennung, Reihe, Krypton, Löschgas, Narbe), liest nur die eigene Essenz (`before_count`). Alle Hooks der Zählung lesen fertige Mengen (`set_at`, die Funktionen auf `_of`), nie `essence_id` direkt.
- Der Phosphor-Speicher sammelt über den ganzen Lauf und leert sich nie; nur ein Essenztausch räumt ihn (`clear_essence_state`).
- Tscherenkow verbrennt je Schlag 1 Energie: beide Wertungs-Läufe führen den laufenden Rest, gebucht wird einmal aus `energy_spent` der Schrittliste.
- Einmal je ZUG statt je Zündung zahlen Zyanidgas und Schwarzlicht; die Sternschnuppe kritet nur an der ersten Zündung. Sternschnuppe und Gammablitz kriten nur in der ersten Hand (`CTX_FIRST_HAND`).
- Tests: `test/unit/test_essence_effects.gd`, `test/unit/test_essence_charms.gd`, `test/unit/test_essence_card.gd`.

## Module (ComboPart)
- `combo_parts`: REIHE (`ComboRows`, 0 = die seltenste) → `ComboRows.SLOTS` Plätze. Lesen über `parts_of(row)`; die Wertung bekommt `scoring_parts()` und fragt mit der Kombination, `ComboPartEffects.chip(combo_parts, key)` schlägt deren Reihe nach. Gemeisterte Module (`NEIGHBOUR_PARTS`) hängt `scoring_parts()` als GÄSTE hinter die fünf Plätze der Reihe darunter (Reihe 1: darüber): wer einen Wertungs-Platz zeigt, fragt `socket_home(row, slot)`.
- Weg: `stash_part` → `pending_parts` → `install_pending_part_at`, Umstecken `move_part`. Auf dem ZWILLING (gleiche id und Stufe unter V) verschmilzt beides zu einem NEUEN Exemplar am Ziel, Zählstände addiert, nichts geht verloren (`merge_result` fragt vorab, `merge_targets` nennt alle Plätze); ein anderes belegtes Fach tauscht. Ein Paket-Modul (`from_pack`) und ein bei vollem Brett im Schwarzmarkt gekauftes (`from_secret_full`) VERLIEREN das verdrängte. `module_keeps` zählt die erlaubten Einbauten, auch einen verschmelzenden; der Rest verfällt (`last_lapsed_parts`).
- Platz hat ein Modul, das einen freien Steckplatz ODER einen Zwilling findet (`can_place`, gerechnet in `ComboRows.room_of`/`claim`; wartende belegen ihren schon). Danach richten sich Topf, Wetten und Schwarzmarkt; dieser verkauft bei vollem Brett nur im Bearbeitungs-Fenster (`secret_part_blocked(offer, editable)`).
- Eine Wertung zündet nur die Module ihrer eigenen Reihe. `CIRCUIT_ENERGY` zahlt nur die Parallelschaltung, der Reihe nach, ohne Energie bleibt sie dunkel.
- Die Kopplung läßt jedes andere Modul ihrer Reihe einmal mehr zählen, je Reihe wirkt höchstens eine (`weight`); `part_count` zählt weiter die Körper, nie die Stufen.
- **Stärke**: `ComboPart.value_at(level, tier)` ist die EINE Quelle: Wert der Stufe (`VALUES`) plus `ROW_BONUS` je Reihe über der untersten; `tier` ist überall `ComboRows.tier_of(row)`. `merged_chip(sockets, tier, energy)` nennt jedes Modul so oft, wie es zählt (Kopplung), und stellt es auf seine Reihe (`part.tier`, Laufzustand); `firing_base`, `firing_mult`, `die_retriggers`, `scoring_energy` lesen nur diese Liste. `combo_values`, `growth_of`, `crit_steps`, `scoring_money` bekommen `tier` als Argument. Gesammelte Stände (`counter`) kennen keine Reihe, nur ihr Wachstum. Der Nebenschluß nennt ALLE Auslösungen der übrigen Würfel; `die_retriggers` zieht die erste ab. `firing_mult` ist gebrochen (Lötpunkt II: 1,5).
- Tests: `test/unit/test_combo_rows.gd`, `test_combo_merge.gd`, `test_combo_parts.gd`, `test_combo_parts_wave2.gd`, `test_combo_row_strength.gd` (jedes Modul, jede Stufe, jede Reihe auf beiden Wertungs-Wegen).

## Stempel und Prägung (docs/plan_block_brett.md, docs/plan_stempel_riegel.md)
- Die Bank trägt `bench_blocks()`: EINEN Block (`BENCH_BLOCKS`), den der Spieler wählt (`bench_block`, auf die Blockzahl geklemmt; ohne Würfel keiner = Fehler "row"). `choose_bench_block(k)` ist nur in der Etappe und außerhalb der Blöcke gesperrt; ein geprägter und ein ausgesetzter Block sind wählbar; ein Wechsel meldet `press_changed`. `begin_stage` behält die Wahl und klemmt sie nur. Test `test_press_cards`.
- Das Brett: Spalte = Würfel des Blocks, Reihe = Seite nach `DieNet.LINE`. Gültig ist ein Brett-Eintrag nur, wo der Bank-Block Würfel trägt (`_bench_width`). Gebucht wird über `CardStamping.apply_board(dice, stamp, col, row, cell, turns, terms)`, `terms` kommt aus `GameRun.card_stamp_terms()`; eine Lage neben dem Brett oder auf leerem Sitz bucht nichts.
- Folge INNERHALB eines Stempels: Werte und Materialien Zelle für Zelle → Faktor und Verdoppler → Operatoren (Spiegel, Raster, Prisma) → Pfeile. So vervielfacht ein Faktor schon die neuen Augen, und der Pfeil hebt auf das Ergebnis.
- Pfeil: zielt auf den Brett-Nachbarn, auch auf einem anderen Würfel, und HEBT nur (sonst `BossStamp.FIZZLE_LOW`); mit dem Lötkolben (`pointer_add`) addiert er. Spiegel: Gegenseite desselben Würfels. Material-Zelle (`apply_material`): fremdes Material wird samt Zellen-Stufe überschrieben; dasselbe hebt um eins, wenn die Zelle mindestens die Stufe der Seite trägt und die Seite unter III liegt, sonst `FIZZLE_LEVEL`. Prisma trägt das Material samt Stufe. Was verpufft, meldet seinen Grund als `FIZZLE_*`.
- Plan-Eintrag: `{uid, seat, col, row, cell, turns, die, block}`, `seat` ist `PRESS_SEAT_BOARD`, `PRESS_SEAT_SOUL` oder `PRESS_SEAT_CLAMP` (Katalysator). Essenz: `die` ist ihr Pool-Index, `block` das Brett (0; fehlt es, das Brett ihres Blocks). `press_plan_error(plan, discharge)` nennt den Grund als Schlüssel, `press_preview(plan)` rechnet je Brett Kopien (`boards`), `press_cards(plan, rng, discharge)` bucht alles oder nichts: Brett → Essenzen. Jeder Schritt trägt `board` und `shot` (die Lage). Der Code rechnet über `BENCH_BLOCKS` Bretter, im Spiel ist es eines.
- Stempel dürfen sich überlappen; jeder wirkt auf den Stand, den der vorige hinterließ. Die Reihenfolge im Plan ist also eine Spielentscheidung.
- Kosten: auf dem Brett 1 Ladung; mit der Blitzlichtbirne prägt die letzte doppelt (`press_strikes`, auch in der Vorschau); auch eine Essenz kostet 1 und füllt je Prägung EINEN Würfel; gemeistert (Halogen, Helium, Argon) hat sie zwei, die leere rettet auch die Zwinge nicht.
- ENTLADEN ist der Schalter `discharge` von `press_plan_error`/`press_cards` für die GANZE Prägung, nur mit dem Entlader (sonst `"no_discharge"`): jeder Stempel nimmt ALLE Ladungen und prägt `discharge_shots` mal an zufälliger gültiger Stelle; die Lage im Plan zählt nicht. Kosten `discharge_cost(plan)` = 1 Energie je Stempel (zu wenig: `"energy"`, nichts gebucht). Essenzen, Katalysatoren und Sonderstempel lehnt `discharge_refusal` ab. Die Zahlen und Zufälle (Kondensator, Restladung, Rückgewinnung, Überschlag, Nachglühen, Nachzündung, Flächenbrand, Überspannung) rechnet allein `ExpansionRig` (Abschnitt „Entlader“); Treffer außerhalb der Bank tragen `board` −1 und `block`, Nachglühen zählt `DieDefinition.discharge_hits`.
- Höchstens `PRESS_READERS` Einträge; Essenz und Erdungsklemme zählen mit.
- `pressed_blocks`: jeder Block nimmt EINE Prägung je Besuch (`block_pressable`; ein zweites Mal ist `"spent"`), `begin_stage` leert die Liste. Sie trägt je Prägung einen Eintrag; mit dem Zweiten Druck nimmt EIN Block zwei (`second_press_open`). `presses_left()` zählt die freien Prägungen, in der Etappe 0. `lift_pack` (`Pack.lift`) legt die Stempel-Aufwertungen auf jede Karte, einmal und schon dort, wo sie gezeigt wird; `_stash_pack` ist das Netz darunter. Die Erdungsklemme prägt, ohne zu zählen, auch einen geprägten Block. Während der Etappe ist die Werkstatt zu (Fehler `"closed"`), auch für die Klemme.
- Tests: `test/unit/test_block_board.gd`, `test/unit/test_card_stamping.gd`, `test/unit/test_press_cards.gd`.

## Lager
- `owned_packs` steht immer sortiert (`_type_key`: Sorte, Seltenheit, Inhalt, häufigstes Material; Essenzen hinten). `_stash_pack` ist der EINE Weg hinein und vergibt `pack_uid`. An der uid hängt alles; Indizes brechen mit jeder Sortierung.
- Es faßt `STORE_CAPACITY`. Offene Karten- und Essenz-Wahlen reservieren je einen Platz (`store_reserved`, `store_free`, `store_full`).
- Voll: Käufe buchen nichts, Wetten sperrt es nicht. Eine freie Lieferung geht nie verloren, sie wartet in `store_waiting` und rückt über `_admit_waiting` nach (Signal `store_admitted`). Jeder Weg, der Karten entfernt, ruft `_admit_waiting`.
- `merge_packs` (Verschmelzer) nimmt erst die drei heraus, lagert dann das Ergebnis ein und läßt zuletzt die Wartenden nachrücken; anders herum landete es in der Schlange. Test: `test/unit/test_stamp_merge.gd`.
- Test: `test/unit/test_store_capacity.gd`.

## Die Etappe (docs/plan_ziele_angebote_prestige.md, Belege docs/plan_drei_akte.md; Beute: docs/plan_beute_unter_dem_balken.md)
- `Stage` hält drei Balken: `AMOUNT` (links), `CENTER` (Mitte), `RARITY` (rechts), je `{goal, points, sections, filled, total, runs, rules, hands, combos, blocks, kinds, earned}`. Kosten, Punkte, Stand und ausgelegte Arten leben den GANZEN Lauf: `Stage.new(number, from, target, scale)` übernimmt die Balken der vorigen Etappe; nur `hands`, `combos`, `blocks` und `rules` gehören der Etappe, auch die Zähler laufen über ihre Level hinweg. `runs` der Mitte ist das LEVEL.
- Kosten `cost_of(i, runs, scale)`: `COST_START`, dann das Vorige × `growth_of` (`COST_FACTOR` + `COST_STEP` × schon gefüllte), mal dem Maßstab der Startkosten (`cost_scale`, für alle drei Balken), gerundet wird nur das Ergebnis. Kosten und Punkte sind `float`; `MAX_POINTS` klemmt eine Hand (auch INF), so endet jede Rechnung.
- `_pour` ist die EINE Buchung in einen Balken: die Mitte läuft über, bis die Punkte verbraucht sind, je Durchgang ein Schritt; an den Seiten verfällt der Rest, je Hand höchstens `side_passes` mal voll (1, mit dem Reservekanister 2). `sections_of`: die Mitte beginnt mit `START_SECTIONS` und bekommt alle `LEVELS_PER_SECTION` Level einen Abschnitt mehr bis `MAX_SECTIONS`, die Seiten haben nur den einen.
- MENGE: ein voller Balken links legt `bonus` +1 auf jeden noch nicht verdienten Platz der SICHTBAREN Mitte; er endet mit diesem Durchgang, nicht mit der Etappe. SELTENHEIT: `odds_at(n)` nennt die Anteile nach n vollen Balken rechts: jede Seltenheit ist die vorige mal `ratio_at(n)` = 1 − `ODDS_GAP` · `ODDS_DECAY`^n, also nie häufiger als sie; `rise_at(n)` ist die Chance auf ungewöhnlich oder besser. Jedes Stück der Mitte würfelt mit diesen Anteilen, auch die des letzten Abschnitts.
- ZIEL-ETAPPE ist jede `STAGES_PER_GOAL`-te: sie verlangt `target`, das `GameRun` reicht (`goal_level()` = `LEVELS_PER_GOAL` × Nummer des Ziels + `goal_shift` − `goal_relief`; der Nachlaß gilt nur dem nächsten). `at_goal(i)` meint die Mitte in ihr. Freie Etappen sind immer `secured()` und nie zu verlieren.
- Balken-Regeln sind GEPARKT (`BarRule.ENABLED`): nur dann legt `begin_stage` in der Ziel-Etappe eine auf die Mitte (`_lay_rule`, `StageRewards.roll_rule`; `_biting`: beißt sie bei diesen Würfeln nicht, die nächste passende; Gruppe BLOCK erst ab `BLOCK_RULES_FROM`), sie fällt mit dem Ende der Etappe.
- Regeln (`BarRule`) wirken NUR beim Werten für ihren Balken: Augen und Kombinationen über `bar_score_ctx(bar)` (Filter vor der Erkennung, Drossel), alles übrige als Bedingung über `stage.broken(bar, facts)`; bricht die Hand eine, ist sie dort 0 wert. `hand_facts(dice)` zählt die GEWÄHLTEN Würfel. Erkennung, Auswahl und Fumble-Prüfung kennen keine Regel. Stammgast liest `usual_combos()`.
- `StageRewards.roll_kinds` legt für jeden Durchgang nur die ARTEN der Mitte aus (`{kind, big, count, bonus}`), nach `KIND_WEIGHTS`, Wiederholungen erlaubt; eine Art ohne Platz fällt aus der Wahl, mit dem Münzsieb auch Chips, und was ein Abschnitt ankündigt, nimmt den folgenden den Platz (`reserve`), auch über alle Level einer Hand (`GameRun._layer`). Charms, Projektoren und Powerbanks zahlt die Mitte nicht. Seltenheit und Inhalt würfelt erst `roll_pieces`, wenn der Abschnitt voll ist: erst die Grundstücke, dann die aus der Menge (`extra`). Der letzte Abschnitt ist der GROSSE: `BIG_COUNT` Grundstücke, Module in Stufe `BIG_PART_LEVEL`. `room_of` läuft durch alle Stücke einer Hand mit; findet eine Art keinen Platz mehr, fällt sie trotzdem: ein Modul zahlt beim Nehmen seinen Ladenpreis, Energie über dem Deckel verfällt; statt einer Essenz, die es nicht mehr gibt, fällt ein Stempel.
- Folge einer Hand in `GameRun`: `choose_block` → erster Wurf (`note_throw` setzt `hand_open`, zählt `hand_rerolls`) → NEHMEN und Zählung → der Spieler wählt den Balken → `book_hand(points, key, bar, facts, rng)` bucht atomar über `_pour_hand` (`Stage.assign(…, lay)`, dann `_settle_receipt`), dann `_conclude`. `_pour_hand` ist auch die Vorschau und hängt an, was Charms in andere Balken weiterleiten (`Stage.pour`, zählt dort nicht als Hand; Belege `flows` mit `by`): Durchschlagpapier und Zapfhahn in die Seiten, dann Überlaufventil und Durchschlagpapier in die Mitte. Der BELEG (dazu `target`) steht in docs/plan_drei_akte.md, Abschnitt 2; `pieces`, `flyer` und je Schritt `view` (die Balken-Ansicht an seinem Ende, aus `stage.trail`) setzt erst `_settle_receipt`. `stage == null` heißt Eröffnungsladen.
- Galgenfrist (`_fill_bars` → `Stage.fill_missing`): füllt jeden Balken um einen Anteil dessen, was ihm noch fehlt, mehrere nacheinander, je Balken EIN Beleg, keine Hand. Abgerundet, darum macht sie allein nie einen Balken voll; an der Mitte zahlen überschrittene Abschnitte wie immer.
- Ende: gewonnen ist eine gesicherte Etappe mit der letzten Hand (auch einem Fumble) oder mit `finish_stage()`, das vorher je ungespielter Hand 1 ⚡ bucht (Überlauf verfällt, die Zugabe zahlt keine); mit der Aufwertung Zugabe öffnet der letzte Einsatz einmal je Etappe `encore_open`: jeder spielende Block hat noch einen, zusammen EINE Hand, erst danach urteilt `_conclude`; `_win_stage` bucht genau einmal (`last_win`). Verloren (`lost_reason`: `no_goal`) ist nur, wer in der Ziel-Etappe ohne Hand unter dem Ziel steht.
- `shop_open()` sperrt außerhalb des Ladens Käufe, Schwarzmarkt und Prägung.
- Ansichten lesen allein `stage_state()` (Schlüssel: docs/plan_drei_akte.md, Abschnitt 2). `goal` = `{active, number, index, away, target, lead}` ist das laufende, sonst das nächste Ziel; `away` zählt die Etappen, die bis dahin noch beginnen, die Ziel-Etappe eingeschlossen. `prestige` = `{now (gäbe man jetzt auf), worth, step, deals, pending}`, dazu `hands_per_stage` und `retired`. `needed_per_hand` und `margin` rechnen mit allen Händen bis zum Ziel.
	- Balken-Regel (geparkt): `{id, group, name, value, mark, text, combos}`.
	- `kinds` (nur an der Mitte), je Abschnitt `{kind, label, big, count, bonus, paid, earned}`; `earned` = `[{item, label, name, piece, tier, extra, home, shattered}]`. `home` setzt `take_pot`: das Stück ist genommen, nicht zerstört.
	- `preview_assign(i, points, facts)` gibt `{receipt (dazu won), flows, refunded_by, state, lost_reason}` nach der liegenden Hand, ohne zu buchen und ohne etwas zu würfeln: keine `pieces` und `view`, spätere Durchgänge ohne Arten (`loot_count` stimmt trotzdem).
- Tests: `test_stage.gd`, `test_bar_rule.gd`, `test_stage_rewards.gd`, `test_stage_run.gd`, `test_shop_tier.gd`; Helfer `test/stage_drive.gd` stellt Etappen ohne Würfel.

## Der Topf (`Pot`, `PotPrize`)
- Der Topf ist die Beute der Mitte (`pot.loot`), ein Fumble trifft sie bis zum Nehmen. Ein Stück ist `{kind, tier, pack | part | charm | amount}` und wird am Exemplar erkannt (`loot_index`); `serial` macht gleiche Chips und Energien unterscheidbar.
- `room_of(run)` sagt, was Platz hat: Module nur mit freiem Steckplatz oder Zwilling, Charms nur in freie Projektoren, Essenzen nur ungehaltene, Energie nur, wenn sie samt liegender ganz in den Speicher paßt. Charms zieht nur `roll_piece` (Wetten, `BET_KINDS`). Was liegt oder in einer laufenden Wette steckt, zählt als belegt.
- `take_pot()` (nach dem Sieg, ohne Wahl) bucht die Beute atomar und leert den Topf: Stempel und Essenzen über `_stash_pack` (voll: `store_waiting`), Module als `from_pot` nach `pending_parts` (alle werden gesteckt, nie verworfen; ein verdrängtes wird der nächste Einbau), Charms über `_grant_charm`; was keinen Platz mehr findet, zahlt seinen Ladenpreis; Chips werden Geld; Powerbanks bauen den Speicher aus, BEVOR die Energie hineingeht (Überlauf verfällt). Beleg `{money, energy, packs, parts, uids, charms, powerbanks, projectors, loot}`. `begin_stage` nimmt einen noch offenen Topf selbst.
- Am Ende von `take_pot()` steht das ANGEBOT (`run.offer`, `RunOffer.roll`): erst dann stimmen Energie, Lager und Ports. `can_fulfil` prüft Auslage UND Buchung (die Karte Prestige liegt nur mit `Prestige.ENABLED` aus). `book_offer(index, charm, block)` bucht alles oder nichts, ein Charm weicht nur, wenn sonst kein Projektor frei wäre (erst `sell_charm`, dann der Port); `begin_stage` verwirft ein offenes. Hinten liegt, wem mehr als ein Drittel des Wegs von `last_goal` zum Ziel fehlt. Test `test_run_offer`.
- `round_cleared_income()` zahlt einmal je gewonnener Etappe das Grundeinkommen (`STAGE_INCOME`), dazu den geparkten Wartungsvertrag, NACH den Etappenende-Charms, die es also nicht mitrechnen (Beleg `{money, base, keep}`; scene_root bzw. `RoundEngine.finish`, Beleg `cleared_income`).
- Die Anzeige liest `pot_state()` = `{loot, fumbles, next_fumble ({n, items}), payout}`. Tests `test/unit/test_pot.gd`, `test/unit/test_pot_prize.gd`.

## Expansions, GEPARKT (`ExpansionRig`, Plan-Entscheidungen in docs/plan_apparate_und_topf_bau.md, Abschnitt A)
- `ExpansionRig.ENABLED` (static var, `false`): nichts davon liegt aus, wird gewählt oder gezeigt; Tests schalten ein und stellen zurück. „Runde“ meint hier die Etappe. Ohne Gegenstück in den Etappen sind Freigabe (Aufschub) sowie Fallback und Puffer (Punktverlust beim Fumble).
- `GameRun.rig` besitzt höchstens `ExpansionRig.MAX_OWNED` Expansions samt Hand-, Runden- und Laufzustand. Fakten kommen als Parameter; gleiche Patches addieren sich (`sum`).
- Aufruf-Folge (Spiel UND `RoundEngine`, siehe deren Kopf): Rundenbeginn `rig.begin_round` (in `begin_stage`), dann die Ansage (`announce`, `call_pending`, `choose_monochrome`); je Hand `begin_hand` → Wurf `note_throw` → fehlgeschlagener Neuwurf `resolve_failed_reroll` → Nehmen `roll_hand_chance` (`CTX_RIG_PLAN`) und `note_take`; Etappenende `round_end_rig_income`, `round_cleared_income`, dann `take_pot`; neue Etappe `rig.new_leg`.
- In der Wertung stehen Expansions ganz hinten: nach den statischen Charms die additiven Schritte (`hand_steps`), dann die Schluß-Faktoren (`final_steps`), dann die EINE Rundung. Shader wächst die Kombination VOR der Wertung, Runtime und Rekursion ändern die Zahl der Auslösungen in der Würfelphase.
- ÜBERSPANNUNG: eine Entladung merkt den Bank-Block in `sit_out_next`; `begin_stage` macht ihn zu `sit_out_block` (`sitting_out_block()`, `sitting_out_dice()`): er hat diese Etappe keine Einsätze.
- Wahl nach der Etappe (`stage_choice_kind`): bis `EXPANSION_STAGES` (= `MAX_OWNED`) `expansion_offers` → `take_expansion`; nach `PATCH_STAGE` drei Patches ab `RARE_PATCH_RARITY` ohne Firmware (`rig.roll_rare_patches`), nach `FIRMWARE_STAGE` die Firmware, beide in `firmware_offers` → `take_firmware(index, slot)` (gratis). Gekauft wird im Patch-Feld über `buy_patch(patch, price, slot)`; ist die Expansion voll, nennt `slot` den Patch, der weicht. Das Feld liest `expansion_field_state()`.
- Tests: `test/unit/test_expansion_rig.gd`, `test/unit/test_expansion_rig_dice.gd`, `test/unit/test_rig_hooks.gd`, `test/unit/test_expansion_catalog.gd`.

## Energie und Schwarzmarkt
- Der Speicher beginnt mit `START_ENERGY_ROWS` Reihen und wächst in ganzen Reihen (`ENERGY_ROW`, `storage_rows`, Powerbanks) bis `ENERGY_CAP_LIMIT`. Überlauf verfällt immer.
- `add_energy` bucht zuerst, ihr Licht bucht nie; was über den Deckel geht, meldet sie zurück.
- `secret_stock` hat `secret_bays()` Einträge: `SECRET_BAYS` (zwei), nach dem ersten erreichten Ziel dazu der Tresor (`_open_vault`: zuerst ein Projektor, außer einer liegt schon aus oder alle Ports sind belegt; danach ein Fach wie jedes); jedes Fach würfelt der Reihe nach Projektor (nie bei vollen Ports), Powerbank (nur solange `powerbank_price()` ≥ 0), Charm (selten oder legendär, Preis `SECRET_CHARM_PRICES`; kein Charm ist garantiert), Essenz-Paket „Hinterzimmer“, sonst Sonderbestand (ein Modul, ein Katalysator oder eine starke Gravur-Karte). Projektor, Powerbank, Charm und Paket liegen nie unverkauft in zwei Fächern (`_secret_listed`); nie ein leeres.
- Das gezeigte Stück ist das gekaufte: gewürfelt wird beim Auslegen. `secret_offer_price` ist die einzige Preisquelle (erst der Anteil der ausgebauten Schwarzen Katze, dann der feste Nachlaß der Hehlerware); `reroll_secret_offer(index)` würfelt genau ein Fach neu, auch ein verkauftes.
- Chancen wie `secret_projector_chance`, `secret_powerbank_chance` und `secret_charm_chance` sind `static var`, damit Tests sie festhalten; wer sie setzt, stellt sie danach zurück.
- Charm-Plätze sind Projektoren: `charm_capacity()` = `projectors` (`START_PROJECTORS` bis `MAX_PROJECTORS`). Ohne freien Platz kein Kauf, geprüft VOR dem Zahlen.
- Test: `test/unit/test_secret_shop.gd`.

## Pakete und Laden
- Jedes Paket zeigt `PackChoice.OPTIONS` und erlaubt `PackChoice.PICKS`. `purchase_card_pack` (Karten- und Essenz-Pakete) zahlt und öffnet im selben Zug in `pending_pack_choices`; mehrere warten und öffnen nacheinander. `confirm_pack_choice` bucht die Wahl, `reshuffle_pack_choice` mischt einmal je Paket für Energie neu.
- `purchase_module_pack` legt die Optionen nach `pending_parts` und erlaubt einen Einbau (`module_keeps`). `purchase_pack` kauft eine einzelne Sonder-Karte.
- Das Regal hat feste Bahnen (`SHOP_PACK_LANES`: Zahlen, Material oder Sonder nach `CardPack.EXTRA_WEIGHTS`, Essenzen, Module). `ShopStock.roll(run)` würfelt es für Spiel UND Simulator; ohne Expansions steht auf dem Platz des Patch-Felds ein vierter Charm (`shop_charm_slots`); was ausliegen darf, sagt überall `offerable_charms()` (mit gemeistertem Krypton ohne Tarnkappe); vor dem Gewürfelten legt `roll` die ZUSAGEN gesperrt aus (`open_promises`, `promises_laid`: höchstens zwei Charms, je ein Essenz- und Modul-Paket mit `sure`), im Eröffnungsladen dahinter den Stammplatz; Ausgebautes kommt innerhalb seiner Seltenheit `CardPack.PULL`-mal so oft, bei den Charms auch, was einen Ausbau hat (`TRIAL_PULL`, nur für den Versuch; beides zusammen zählt einmal, `charm_pot`); die Folge der Zufalls-Aufrufe ist Teil der Regel, sonst ändern gleiche Seeds ihr Ergebnis. Ab `SHOP_SPECIAL_TIER` kann ein Sonderposten das Paket der zweiten Bahn ersetzen.
- AUSBAU im Regal: je Platz fällt erst die Seltenheit wie immer (nur eine, die der gewöhnliche Vorrat noch hat; ein Ausbau allein öffnet keine). Hat ein eigener, unausgebauter Charm eine Richtung GENAU dieser Seltenheit, liegt sie mit `WAY_CHANCE` anstelle des gewöhnlichen Charms (`roll_way`), sonst wird nie nachgewürfelt. Höchstens eine je Regal, eine gesperrte zählt mit; was in diesem Besuch schon auslag (`Spread.shown_ways`), kommt auch im Nachschub nicht wieder (`roll(…, same_visit)`). Der Zufall wird nur gefragt, wenn eine paßt: ein Lauf ohne ausbaubaren Charm behält sein Regal je Seed. Der Preis folgt der Seltenheit der Richtung. `drop_lapsed` räumt Angebote ohne ihren Charm, ihr Platz bleibt bis zum Nachschub leer (`lapsed`).
- Preise laufen allein über `ShopStock.pack_price` und `ShopStock.charm_price` → `GameRun.shop_price`.
- Tests: `test/unit/test_shop_stock.gd`, `test/unit/test_pack_choice.gd`, `test/unit/test_card_pack.gd`, `test/unit/test_module_pack.gd`.

## Nebenwetten, GEPARKT (SideBet, docs/plan_wetten_aus_dem_topf.md)
- `SideBet.ENABLED` (static var, `false`): keine Auslage, kein Setzen; Tests schalten ein und stellen zurück. „Runde“ meint hier die Etappe.
- Eine Wette lebt vom Topf: Einsatz ist ein genanntes Stück Beute; der Gewinn ist ein fertiges `PotPrize`-Stück (`prize`), das gezeigte ist das gebuchte. `TEMPLATES` hält nur Bedingung, Quote und Freischalt-Stufe.
- `roll_offers(count, tier, cost, run, rng)` legt höchstens so viele Wetten aus, wie Beute liegt, jede auf ein anderes Stück (`stake_loot`). Alle Angebote teilen sich einen `room`; ein Charm liegt höchstens einmal aus und steht dann vorn (`_charm_first`), denn nur über der obersten Fassung ist Platz für eine Diskette.
- Punktziele skalieren aus `cost` (Kosten der sichtbaren Mitte) und sind ab dem Auslegen eingefroren.
- `place_side_bet(bet)` nimmt den Einsatz sofort aus dem Topf (`take_loot`): kein Fumble trifft ihn, kein Stück wird zweimal gesetzt.
- `resolve_side_bets` steht vor `take_pot`: Gewinn und zurückkehrender Einsatz (`returns_stake`) gehen nach `pot.loot` (`awarded`, der Gewinn zuerst). Verloren oder Runde nicht geschafft: der Einsatz ist fort.
- Jede Runde spielt alle Blöcke: Bedingungen dürfen nie an weniger Händen oder Grubenwürfeln hängen, sonst lohnt der Fumble. Kombinationen zählen GENAU (`COMBO` diese Kategorie, `COMBO_COUNT` genau so oft, nie „oder besser“); `dice_scored` zählt die GEWERTETEN Würfel (mitgewählte Nieten zählen nicht). Genaue Zahlen und `clean` (Fumble verliert) entscheidet erst das Rundenende (`decides_early`).
- Tests: `test/unit/test_side_bet.gd`, `test/unit/test_bet_reward_cards.gd`.

## Simulator: RoundEngine und ShopStock (docs/plan_balance_simulator.md)
- `RoundEngine` spielt eine Etappe ohne Tisch und ist das Vorbild für Wurf, Fumble, Nehmen, Zuteilen und Etappenende in `scene_root`. Das Spiel läuft NICHT über sie: wer dort eine Buchung der Hand ändert, zieht sie hier und in der Tabelle nach, sonst mißt der Simulator ein anderes Spiel.
- Ablauf: `begin_stage()` → `choose_block(k)` → `throw(keep)` → `take(slots, bar)` → letzte Hand oder `finish_stage()` → `finish()` → `take_pot()` → `book_offer`/`decline_offer`. `preview(slots, bar)` wertet ohne Buchung unter den Regeln des Balkens: `{key, slots, total, breakdown, free_total, broken, hidden, facts}`; wertet eine Hand dort nicht, bringt sie 0 und ist verbraucht.
- Was im Spiel die Zeremonie bucht (Zündungs-Geld, Etappenende-Charms), buchen hier `_book_take_ceremony` und `_book_stage_end_charms`. `finish` zahlt auch das Einkommen der Etappe (`cleared_income`). `finish()` gibt `{won, win, money, energy, run_won, cleared_income}`.
- Der Wurf ist ein Zufalls-Index je Würfel aus dem GLOBALEN Generator, ein Lauf also über `seed(n)` wiederholbar, solange ein Faden spielt.
- `tools/sim/` spielt dieselben Etappen über `RoundEngine`: `sim_run.gd` fragt den Bot je Hand nach Block (`pick_block`), Balken (`pick_bar`) und Beenden (`wants_finish`), Antworten der Bots in `sim_bot_*.gd`. Im Protokoll heißt die Etappe weiter `round` (report.py, ablate.py). Einstieg `sim_main.gd`, Pakete `batch.py`. Tests: `test/unit/test_round_engine.gd`, `test/unit/test_stage_effects.gd`, `test/unit/test_sim_run.gd` (winzige gesäte Läufe, keine Messung).

## Große Augenzahlen
Ab `FaceValue.BIG_FROM` schreibt eine Seite zweiteilig: groß die Kombinationsziffer, klein die Größe. Das ist die einzige Quelle für alle Anzeigen (`DieFaceDisplay.write_value`, `DieNetView.write_value`). Test: `test/unit/test_face_value.gd`.

## Extending content
- **Charm, Essenz, Gravur**: id-`const`, Fabrikmethode und Eintrag in `all()` in `data/`, die Wirkung in der passenden `*_effects.gd` über dieselbe id. Eine Registrierung gibt es nicht. Asset-Dateiname = id.
- **Charm**: erst entscheiden, wo er hingehört (oben, „Wo ein Charm hingehört“). Betrifft er Laden, Preis, Fumble oder Etappenende: Hook in `CharmEffects`, Aufruf in `GameRun`, `scene_root` UND `RoundEngine`.
- **Essenz**: ab `Essence.Rarity.RARE` braucht sie genau EINEN Charm in `Charm.ESSENCE_REQUIREMENT`; derselbe Eintrag sperrt den Charm, solange seine Essenz nicht im Pool liegt (`Charm.offerable`, `pool_essence_ids`). Test: `test/unit/test_charm.gd`.
- **Material**: id in `DieMaterial`, Wirkung je Stufe in `MaterialEffects`, Oberfläche je Stufe im Seiten-Shader (`DieMaterial.LOOKS`).
- **Modul**: `ComboPart` (Phase, Rarität, Preis) und Wirkung in `ComboPartEffects`; eine neue Phase gehört in beide Wertungs-Läufe.
- **Balken-Regel**: Eintrag in `BarRule.CATALOG`, die Wirkung in `Stage.ctx_of` (Augen, Kombination) oder `Stage._breaks` (Bedingung); kann sie einen Block ganz sperren, ein Fall in `StageRewards._block_can_score`.
- **Patch**: Eintrag in `Patch.CATALOG` (Expansion, Name, `values` je Seltenheit, Satz mit `{v}`), Zeichen in `Patch.glyph_lines`, die Wirkung über `sum(id)` bzw. `firmware(id)` im passenden Hook von `ExpansionRig`; eine Firmware braucht `firmware: true` und ggf. `ABOLISHED_BY`. Lexikon und Feld lesen den Katalog von selbst.
- **Expansion**: id in `Expansion.IDS`, `NAMES`, `RULES`, Zeichen `expansion_<id>` in `Patch.glyph_lines`, Modell `assets/models/expansions/expansion_<id>.glb`, die Regel in `ExpansionRig` (Angebot `offers`, Hooks) und, wo sie die Wertung berührt, in beiden Wertungs-Läufen.
- **Nebenwette**: Eintrag in `SideBet.TEMPLATES`; eine neue Bedingung braucht ihren Fall in `evaluate`, `live_state`, `progress_fraction`, `stand` (gezählter Stand), `short_goal` (drei Wörter für die Fassung) und `goal_parts`, dazu ihren Zähler in `RoundEngine.side_bet_stats` und `scene_root._side_bet_stats`.
- **Neuer Wertungs-Schritt**: in alle gespiegelten Läufe, in `RoundLog.flatten` und mit einem Test, der Schrittliste und `score_category` vergleicht.
