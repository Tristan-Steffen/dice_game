# scripts/core/ — pure Logik ohne Nodes: Wertung, Effekte, `GameRun`, Simulator

`core/` kennt nur sich selbst und `data/`. Zahlen stehen in den genannten Konstanten; hier stehen die Regeln.

## Klassen
- `GameRun`: der ganze Laufzustand (Geld, Energie, 24 Würfel in `owned_pool`, Charms, Stempel in `owned_packs`, Module, Wetten, die Etappe `stage`, Topf `pot`, Expansions `rig`) und JEDE Buchung. Views ändern nur über seine Methoden, er meldet über Signale.
- `DiceScoring`: Erkennung und Wertung. `CharmEffects`, `MaterialEffects`, `EssenceEffects`, `ComboPartEffects`: die Wirkungen, statisch und über die id verteilt. `EtchingEffects` hält nur `MIN_FACE_VALUE`.
- `ScoreBreakdown`: dieselbe Wertung als Schrittliste für die Zähl-Zeremonie. `RoundLog`: die Chronik der Etappe; `flatten` macht daraus einen Schritt je Auslösung, jeder mit eigenen After-Ständen, damit der Rückblick auch rückwärts springen kann.
- `CardStamping`: die EINE Buchung eines Stempels oder einer Essenz auf Würfel.
- `PackChoice`: ein geöffnetes Paket. `DiceOffer`: alle Essenz-Würfe (`roll_essence`, `roll_soul_cards`, `bet_soul_rarity`). `ShopStock`: das Regal der Theke. `SideBet`: eine Nebenwette.
- `Pot`: der Topf (Gems je Stückelung, Wert, Beute; Formel, Stückeln, Verschmelzen). `PotPrize`: die Preisleiter nach Seltenheit, Prägung der Hand und die Gewinne nach dem Boss. `ExpansionRig`: die Regeln der Expansions und Patches, rein, ohne `GameRun`.
- `Stage`: EINE Etappe rein, ohne `GameRun` (Balken, Bosse, Phase, Belege). `StageRewards`: würfelt sie fertig (Löhne, Konditionen, Boss-Löhne).
- `RoundEngine`: eine Etappe ohne Tisch. `RerollOdds`: die Stufe des Fumble-Risikos eines Neuwurfs. `FaceValue`: Darstellung großer Augenzahlen. `GameSettings`: Lautstärken, Vollbild, Tempo und Jukebox in `user://settings.cfg`.

## Grundregeln von GameRun
- Ungültig heißt: nichts gebucht (leeres Dictionary, `null`, `false` oder −1 zurück). Jede Buchung ist atomar und liegt VOR dem Licht.
- Jede Änderung an einem Pool-Würfel meldet sich über das EINE Signal `pool_changed` (von außen `note_pool_changed()`); `scene_root._on_pool_changed` ist der eine Auffrisch-Weg. Nie eine einzelne Ansicht flicken, sonst zeigen Vorrat und Bank verschiedene Würfel.
- Trays, Grube und Bank halten DIESELBE Instanz wie `owned_pool[i]`: Inhalt wird in die Instanz geschrieben, nie die Instanz ersetzt. An `get_instance_id()` hängen der Phosphor-Speicher. Wer einen Würfel nur vorführt, ruft vorher `instantiate()`.
- `add_money` ist der EINE Weg für Einnahmen (Overflow prüft dort den Wraparound). Kaufen darf, wer `can_afford(price)`: mit Overflow bis `-credit_limit()`. Gebühren und Abzüge bleiben auf vorhandenes Geld geklemmt.
- Die Ladenstufe `shop_tier()` = 1 + `SHOP_TIERS_PER_STAGE` je gewonnener Etappe; daran hängen Charm-Rarität, Seltenheits-Gewichte der Pakete, die Stücke der Abschnitte, Sonderposten und die halbe Nachschub-Gebühr (`TIER_…`, `SHOP_SPECIAL_CHANCE`, ungemessen).
- `charm_ids()` löst Totems auf ihr Vorbild auf; wer einen Charm am Dock ANZEIGT, rechnet die Position über `charm_slots()` um.

## Vorrat und Blöcke (docs/plan_etappe_drei_balken.md)
- Sitz i gehört Block i / `BLOCK_SIZE`; `BLOCK_COUNT` Blöcke, jeder mit `USES_PER_BLOCK` Einsätzen je Etappe (`block_uses`, `uses_left(k)`, zusammen `hands_left()`). Der Spieler wählt den Block jeder Hand (`choose_block`); er bleibt gewählt, solange er Einsätze hat (`chosen_block`, sonst −1), und steht ab dem ersten Wurf fest (`hand_open`).
- `swap_pool(a, b)` tauscht nur INNERHALB eines Blocks und meldet EIN `pool_changed`. Getauscht werden die Instanzen, der Würfelzustand reist mit. Spielen ändert die Ordnung nie.
- Der erste Wurf wirft den ganzen Block, ein Neuwurf die ungehaltenen Würfel DESSELBEN Blocks, beliebig oft. Erst am Hand-Ende (Nehmen oder Fumble) geht der Block in die Ablage.
- Ein Block darf kleiner als sechs sein: die Plätze werden gepolstert, erkannt wird nur, was liegt.
- Phönixfeder (erster Fumble) und Bumerang (erste genommene Hand) lassen dem Block seinen Einsatz, je einmal je Etappe (`phoenix_used`, `boomerang_used`, Beleg `refunded`).
- Tests: `test/unit/test_blocks.gd`, `test/unit/test_round_engine.gd`.

## Erkennung und Hand-Wahl
- `best_hand` geht `HAND_PRIORITY` von oben durch und nimmt die ERSTE zutreffende, nicht gedrosselte Kategorie. Es gibt KEINEN Punktvergleich. Ohne Treffer ist es `NO_HAND` mit 0 Punkten.
- Kombinationsziffer ist Wert % 10 (`_digit`); für die Punkte zählt der volle Wert.
- Straßen laufen auf dem Ziffernring 0–9 mit beliebigem Start und Umlauf. Die Zahnlücke (`CharmEffects.straight_gap_allowed`) erlaubt genau ein Loch, ein volles Fenster gewinnt. Darum reist `charm_ids` durch die ganze Erkennung.
- Der Joker (Polarlicht; `wild_slot`, `wild_value`) nimmt den HÖCHSTEN Wert von `WILD_MAX` (10 = Ziffer 0) bis 1, der die Kategorie trägt. Er gilt nur in der Erkennung und erst hinter dem Paritätsfilter, denn der urteilt über die aufgedruckte Zahl.
- Parität (`CTX_PARITY`) filtert VOR der Erkennung (`legal_indices`); keine Essenz und kein Charm hebt sie auf, auch nicht Krypton oder Vollzähler. Die Indizes danach müssen auf echte Plätze zurückgerechnet sein, sonst feuern Materialien am falschen Würfel.
- Drossel (`CTX_THROTTLED`): die Kategorie wertet nicht, die Hand rutscht auf die nächste.
- `participating` (Kombination) ist nicht `scored` (gewertet): Vollzähler und Nebenschluss (`CTX_SHUNTED`) weiten `scored` auf alle legalen Würfel, Krypton nimmt sich selbst dazu. Geweitet wird auf einer KOPIE, sonst wächst `participating` mit. Kombinations-Charms und Zauberkarte lesen `participating`.
- `scene_root._hand_slots` und `RoundEngine._hand_slots` nehmen dieselben Würfel auch ungewählt auf; wer die eine ändert, ändert die andere.

## Fumble-Regel
- `DiceScoring.is_strictly_better` fragt `options_beat` auf `hand_options` (alle zutreffenden, ungedrosselten Kategorien, ranghöchste zuerst; Eintrag 0 ist `best_hand`).
- Ein Neuwurf ist SICHER, wenn die ranghöchste Kombination der neuen Lage höher steht (dafür zählt auch eine GEDROSSELTE, `lying_rank`; eine ungedrosselte nur, wenn die Lage mehr als 0 Punkte wertet), oder wenn die Lage mehr als 0 Punkte wertet und vorher nichts Wertbares lag oder ihr `top_score` größer ist als der alte — auch durch eine tiefere Kombination. Sonst Fumble. Gleichstand ist ein Fumble.
- Verglichen wird über ALLE liegenden Würfel, die alte Lage mit ihrem eigenen `old_ctx` (in `scene_root` die Schnappschüsse `pre_reroll_values` usw.). Wer einen Würfel-Schlüssel in den ctx nimmt, schnappt ihn dort mit.
- Verzeihen, in dieser Folge: Anker, Löschgas, Ankerklausel, Flickenteppich, dann `resolve_failed_reroll`: Undo, Rollback (stellen den Tisch aus `_throw_snapshot` zurück, kein Fumble für Charms), sonst der echte Fumble. Löschgas nur einmal je HAND, sonst wäre sie unverlierbar; die Ankerklausel einmal je Etappe; der Flickenteppich verbraucht je Fumble eine seiner `PATCHWORK_CHARGES` Ladungen (`use_patchwork`, `Charm.charges` am Exemplar) und ist leer wirkungslos, ein Totem daneben bringt keine eigenen. Verziehen heißt: nichts verloren, auch der Topf nicht; das gilt auch für Undo und Rollback.
- `book_fumble(volcanic, ctx)` ist die EINE Buchung: Zähler (`stage_fumbles`, `farkle_count`, `priced_fumbles`), Aschewolke, Nachbrenner, Trostpreis, Narbe, Scherbengeld, Strafgebühr (nur solange ihr Boss steht; der Aufrufer zerstört den Charm), Einsatz des Blocks, Gems und Beute nach `next_fumble_cost()` = `{n, share, items}`, der EINEN Quelle für Ankündigung und Buchung (Beleg `cost`): der n-te Fumble der Etappe (n = `priced_fumbles` + 1) zerstört `rig.pot_loss(n)` der Gem-STÜCKE (n × `FUMBLE_GEM_STEP`, höchstens alle; abgerundet behalten, `Pot.shatter` zieht zufällig über alle Stückelungen, mit `ctx.rng`) und `rig.loot_loss(n)` zufällige Stücke Beute (`Pot.shatter_loot`, Beleg `loot_lost`). Punkte im Balken faßt er NIE an. Schornsteinfeger: der erste der Etappe hebt `priced_fumbles` nicht (Beleg `uncounted`), bezahlt wird er. Galgenfrist: jeder Fumble senkt alle offenen Ziele (`Stage.ease_goals`); was dadurch voll wird, kommt als `eased`-Belege. Danach die Niederlage (`lost`). Tests `test_fumble_booking`, `test_fumble_content`.
- `RerollOdds` rechnet die angezeigte STUFE (`RISK_BOUNDS`, nie eine Prozentzahl) mit derselben Regel, aber sparsam: erst die Ränge (`qualifying_keys`), Punkte (`score_qualified`) nur, wenn der Rang nicht schon entscheidet; ein höherer Rang gilt ohne Rechnung als punktend. Bis `EXACT_LIMIT` Ausgänge der Reihe nach, sonst geseedete Stichproben bis `SAMPLES`; Schluß, sobald die Stufe feststeht (Rest kann sie nicht kippen bzw. Wilson-Band in einer Stufe, ab `MIN_SAMPLES`). „Sicher“ nur nach allen Ausgängen. `full` rechnet jeden Ausgang voll (Vergleich in `test_reroll_odds`). Es nimmt den ctx des LIEGENDEN Wurfs und zählt Löschgas und Flickenteppich nicht mit.
- Tests: `test/unit/test_dice_scoring.gd`, `test/unit/test_reroll_odds.gd`.

## Scoring trigger order, NO exceptions

### Gezeigte Werte
`shown_values` legt drei Stufen übereinander: Verwandlungs-Kette der Charms (`CharmEffects.transform_value`: 1→6, 2→3, 3→4, 4→5, 5→6, 7 und 9→8, immer die ENDZIFFER, Zehner bleiben; aufsteigend und idempotent) → Schutzgeld-Aufschlag (`shown_by_charms`; NICHT idempotent, darum genau einmal) → Essenz-Linse (Wasserstoff). `DiceScoring.shown_value` beantwortet allein „was zeigt dieser Würfel“. `best_hand` und `score_category` bekommen ROHE Werte; auf den rohen läuft auch der Wertwandel.

### Die Reihenfolge
1. **Kombination**: (`points_for` + Kombi-Wachstum) × `CharmEffects.combo_factor` (Dreifacher Boden, NUR die Basispunkte); Mult = `mult_for` + Wachstum.
2. **Kombi-Module**, Steckplatz für Steckplatz ihrer Reihe (`combo_steps`).
3. **Würfelphase** in `trigger_order`, Würfel für Würfel: Phosphor-Speicher, dann seine Würfel-Trigger, je Trigger alle Seiten-Zündungen und dahinter das Röntgen-Glied.
4. **Krit-Module** (`crit_steps`), jedes Teil ein eigener Schlag.
5. **Statische Charms** strikt in Dock-Reihenfolge, Boni UND Krits an ihrer Position. Darum ist die Ordnung am Dock eine Spielentscheidung.
6. **Expansions** (`DiceScoring.rig_hand`): additive Schritte (`hand_steps`), dann die Schluß-Faktoren (`final_steps`).
7. **EINE Rundung** am Schluß: `DiceScoring.merge_points` = `ceil(Basis × max(1, Mult) × Schluß-Faktor)`, Basis nie unter 0.

PUNKTE sind überall `float` (Wertung, BASIS und MULT samt Schritt-Ständen und Vorschau, Dreifacher Boden, Punkte in Balken und an Bossen, `stage_points`, Hand-Totale): bis ~1,8e308, darüber `INF`, nie NaN, nie `ceili`/`int()` auf Punkte und nie `Vector2`/`Vector3` als Träger (32 Bit, ~3,4e38; `base_and_mult` liefert `PackedFloat64Array`); angezeigt nur über `ScoreBreakdown.format_points` („1.23e45“ ab 1e11, „inf“). Ziele (`MAX_GOAL`), Geld, Energie und Gems bleiben `int`; der Gem-Wert einer Hand liest Punkte nur über `Pot.hand_worth` (log, INF-fest).

Mult ist durchgehend float; Krits werden nur mit `is_equal_approx` verglichen.

### Eine Seiten-Zündung, Schritt für Schritt
1. Augen samt Essenz-Zuschlägen
2. Material additiv
3. Essenz-Mult
4. würfelgebundene Charms additiv, in Dock-Reihenfolge
5. Würfel-Module (`firing_base`, `firing_mult`)
6. Metronom, Stroboskop, Wasserfall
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
- Würfel-Achse: der Essenz-Faktor (der EINZIGE Faktor, `activation_factor_of`; bei geborgten Essenzen das Maximum, nie das Produkt) plus Echo-Kammer (Kopf), Rücklicht (Schluß), Sechserpack, Zauberkarte, die Module Relais, Endstufe, Parallelschaltung und Überstunden (`ComboPartEffects.die_retriggers`) und `EssenceEffects.extra_activations`.
- Seiten-Achse: 1 + Retrigger-Charms (`retrigger_count`, an der Endziffer des VERWANDELTEN Werts) + Quarz (`quartz_activations`, Firnis zählt mit) + weitergegebenes Quarz der Runtime (`rig["passed"]`).
- Jeder Aufrufer reicht ALLE Parameter; ein vergessener fällt still auf seine Vorgabe.
- Das Manometer (`essence_repeat_count`) wiederholt nur, was die ESSENZ tut (Krit, Geld, Wachstum, Glied), nie den Würfel.

### Glieder
Einzige Quelle ist das Röntgenlicht (`essence_link_faces`, `CTX_ESSENCE_LINKS`): je Würfel-Trigger einmal die Gegenseite, hinter dessen Zündungen. Ein Glied bringt eigenen Wert, eigenes Material samt Stufe und die würfelgebundenen Charms samt Krits, aber nie Retrigger, Quarz, Erkennung, Miasma oder Radon.

### Wo ein Charm hingehört
- **würfelgebunden** (`die_charm_base_at`, `die_charm_mult_at`, `die_charm_target_mult_at`, `die_charm_crit_at`): feuert mit seinem Würfel, je Zündung erneut. Der gezählte Wert kommt als `value_override`; Ziel- und Mengenbezüge bleiben an den liegenden Werten.
- **statisch** (`charm_base_bonus_at`, `charm_mult_bonus_at`, `charm_crit_at`): einmal, an seiner Dock-Position.
- **braucht er, was VORHER gezählt wurde**: ein Akkumulator in beiden Wertungs-Läufen (Muster `cascade_mult`); die Charm-Hooks selbst sind zustandslos.
- **schreibt er dauerhaft nach der Hand**: ans Ende von `apply_take_effects` (Muster Gleichrichter), hinter alles Wachsen und Schrumpfen; dort greift kein Schutz.
- **Gebühr**: reitet auf dem Schritt des Charms (`charm_fee_at`) und wird auf das vorhandene Geld geklemmt.
- **Etappenende**: ein Fall in `scene_root._play_stage_end_charms` UND in `RoundEngine._book_stage_end_charms`, in Dock-Reihenfolge, die Beträge einmal vorab gerechnet (`stage_end_income_entries`). Der Zinsgroschen zinst das Geld VOR den Boss-Löhnen (`last_win["money_before"]`); der Notgroschen füllt den laufenden Stand auf.
- **an der Zuteilung**: Überflieger je frisch vollem Abschnitt, Jackpotglocke je frisch vollem Balken (`CharmEffects.bar_income_entries`, gebucht in `_pay_bar_charms`, Beleg `flyer`). Das Füllhorn zahlt am Etappenende bei `ENCORE_BARS` vollen Balken (`apply_encore`).
- **Takt**: „erste Hand“ ist `CTX_FIRST_HAND` (`GameRun.first_hand()`: noch keine genommene Hand in dieser Phase, der Ruf zählt neu; lesen über `DiceScoring.first_hand_in(ctx)`, beim Nehmen der letzte Parameter `is_first_hand`). Nur der Goldrausch gilt allein der ersten Hand der ETAPPE. „Dritter Einsatz“ ist `CTX_LAST_USE` (`last_use()`: es ist nur noch einer übrig, ein zurückgegebener verschiebt ihn). Hände, Fumbles, Auslösungen, Krits und blanke Würfel zählt jeder Block für sich (`block_mark(MARK_…)`, `CTX_BLOCK_…`), bis zur nächsten Etappe.
- **Ablage**: die Würfel aller Blöcke, die in der Etappe schon gespielt haben, jeder einmal. Liegt ein Würfel zugleich in der Grube, wächst er nur dort (Radioteleskop).

Jeder Krit ist ein eigener Schlag (`crit_steps`), nie ein zusammengefaßtes Produkt: Ozon, Grubengas und Trinkgeldglas zählen einzelne Schläge. Ein Faktor von genau ×1 ist keiner.

### Der ctx
- Schlüssel sind die `CTX_*`-Konstanten in `DiceScoring` und `CharmEffects`, nie nackte Strings: ein Tippfehler fiele sonst still auf die Vorgabe zurück.
- Würfelgebundene Schlüssel müssen in `scene_root._score_ctx_for_slots` UND `RoundEngine.score_ctx_for` auf die Auswahl umgeschlüsselt werden, sonst urteilt die Vorschau still über falsche Würfel.
- `CTX_PIT_VALUES` (nur im umgeschlüsselten ctx) trägt die gezeigten Augen ALLER liegenden Würfel: Vorreiter, Zwillingsring und Snake Eyes lesen über `CharmEffects.pit_values` die ganze Grube, nicht die Auswahl. Ganze Würfe (Fumble-Vergleich, `RerollOdds`) kommen ohne ihn aus.
- Die Schrittliste rechnet in Auswahl-Indizes; `RoundEngine.remap_breakdown_to_slots` setzt sie auf echte Plätze zurück. Ein neues Feld mit Würfel-Index gehört dort hinein.

### Expansions in der Wertung
- Das Rig reist als `CTX_RIG` (nur gelesen) samt `CTX_RIG_FACTS` aus `GameRun.rig_score_ctx()`; ohne Expansion fehlt der Schlüssel und die Wertung kostet nichts.
- `rig_hand` rechnet je Hand einmal: weitergegebenes Quarz der Runtime (`ExpansionRig.pass_quartz`: Auslösungen, keine Material-Ids; die Würfel bleiben, nur der Installer kopiert beim Nehmen Quarz I), Shader-Wachstum (gespeichert + laufende Hand, vor der Wertung; Relief liest die gewertete Stufe), weitere Zündungen.
- Weitere Zündungen (Threading, Rekursion, Schleifenzähler) sind eine eigene Gruppe HINTER den Antritten eines Würfels, ohne Glied. Gewürfelt wird beim Nehmen EINMAL (`GameRun.roll_hand_chance` → `CTX_RIG_PLAN`); ohne Plan zählt nur der sichere Teil.
- Fumble-Vergleich und `RerollOdds` rechnen über `safe_ctx`: ohne Expansion-Schritte, Schluß-Faktoren und Plan.
- `apply_take_effects` und `plan_activation_money` bekommen das `rig` der Schrittliste (auf dieselben Slots umgerechnet, `RoundEngine.remap_rig_info`).
- Tests: `test/unit/test_expansion_scoring.gd`, `test/unit/test_expansion_run.gd`.

## Nehmen: die Buchungsfolge
`RoundEngine.take` zeigt sie ohne Zeremonie, `scene_root` geht denselben Weg:
1. Schrittliste bauen und das Zündungs-Geld anheften (`plan_activation_money`, `attach_activation_money`), mit dem Stand VOR jeder Buchung.
2. `book_combo_scored` (Zählwerk, Schwingkreis, Nachbrenner, Münzprüfer) und `book_part_energy`.
3. Die Hand zahlt ihre Gems (`pay_hand_gems(points, rng, hand_dice)`; darin behalten geparkte Anteil-Wetten ihren Teil, Beleg `taxed`).
4. Die Beträge der Zeremonie: je Würfel Straßenmusiker und Zündungs-Geld, je Charm Gebühr, Rampenlicht und Trinkgeld.
5. `apply_take_effects` schreibt die Würfel; danach Phosphor, das Rig (`note_take`, samt Installer), verbrannte Energie, Kupfer-Energie, `note_pool_changed`, Geld des Zuges.
6. Block in die Ablage, dann ALS LETZTES `book_hand(points, key, boss)`: Einsatz, Zuteilung oder Warten, Sieg und Niederlage.

`TakeReport.money` wird gebucht; `activation_money` und `tip_money` sind dort nur GEMELDET, weil die Zeremonie sie zahlt. Beides zu buchen zahlte doppelt.

## Materialien
- Stufe je Seite in `DieDefinition.levels` (0 ohne Material, sonst 1 bis `DieMaterial.MAX_LEVEL` = 3). `set_face_material(face, id, level)` setzt Material samt Stufe, `raise` hebt um eins. Firnis hebt jedes Material beim Zählen UND Nehmen um eine Stufe (`EssenceEffects.boosted_level`), die Stufe in der Def bleibt; der ctx trägt immer die echte.
- Jede Stufe ist ihre eigene Formel, ohne Mindest- oder Höchstwert (Tabelle in `docs/plan_material_stufen.md`): Rubin +Mult, auf III + Augen; Bernstein Basis 20 + Augen, 10 × Augen, Augen² (float); Gold Geld aus den Ziffern der Augen (Einer, Einer + Zehner, Quersumme; `gold_digits`); Knochen wächst +3, 10 %, 20 %; Glas kritet ×2, ×3, × höchste Ziffer (×1 ist kein Krit) und schrumpft danach 20 %; Kupfer 1/2/3 Energie; Quarz 1/2/3 weitere Seiten-Auslösungen. Ziffern liest jede Zündung am Wert, mit dem sie beginnt. Zahlen: Konstanten in `MaterialEffects`.
- Stütz-Charms legen auf jeder Stufe einen AUFSCHLAG auf ein Material, nie einen Faktor. Der Härteofen verdoppelt nur die Auszahlung der Stufe III (`payoff_repeats`), nie den Schwund.
- Material-Krits fallen in der Würfelphase; die additive Vorschau `mult_bonus` kennt sie darum nicht.
- Tests: `test/unit/test_material_effects.gd`, `test/unit/test_copper.gd`.

- `shielded_loss` (Stickstoff) halbiert jeden Augen-VERLUST der eigenen Seite, mindestens um `LOSS_SHIELD`, nie einen Gewinn, nie was Miasma den Mitwürfeln gibt, nie den Gleichrichter.

## Essenzen
- Eine Essenz gehört dem ganzen Würfel und wirkt, sobald er wertet. Auf Würfel kommt sie nur als Essenz-Karte an der Prägebank.
- Unikate im Besitz (`owned_essence_ids`, Würfel UND Karten) fallen nicht noch einmal. Schwarzmarkt-Essenzen (nicht in `Essence.tradeable()`) zieht nur das Essenz-Paket „Hinterzimmer“.
- `DiceOffer.soul_pack_rarities`: eine Option trägt die Seltenheit des Pakets, zwei höchstens diese; das Hinterzimmer (`CardPack.secret`) würfelt alle drei ab selten.
- Quintessenz borgt NUR BEIM ZÄHLEN, von den gewerteten Würfeln direkt links und rechts in der Zählreihe (mit Alkahest von der ganzen Reihe). `CTX_ESSENCES` trägt die eigenen Essenzen; `DiceScoring.counted_ctx` setzt hinter `hand_shape` die geborgten ein, das Nehmen ruft `effective_sets` mit derselben Reihe (`UNCOPYABLE` bleibt außen vor). Was vorher entscheidet (Erkennung, Reihe, Krypton, Löschgas, Narbe), liest nur die eigene Essenz (`before_count`). Alle Hooks der Zählung lesen fertige Mengen (`set_at`, die Funktionen auf `_of`), nie `essence_id` direkt.
- Der Phosphor-Speicher sammelt über den ganzen Lauf und leert sich nie; nur ein Essenztausch räumt ihn (`clear_essence_state`).
- Tscherenkow verbrennt je Schlag 1 Energie: beide Wertungs-Läufe führen den laufenden Rest, gebucht wird einmal aus `energy_spent` der Schrittliste.
- Einmal je ZUG statt je Zündung zahlen Zyanidgas und Schwarzlicht; die Sternschnuppe kritet nur an der ersten Zündung. Sternschnuppe und Gammablitz kriten nur in der ersten genommenen Hand der Etappe und im Bosskampf (`CTX_FIRST_HAND`).
- Tests: `test/unit/test_essence_effects.gd`, `test/unit/test_essence_charms.gd`, `test/unit/test_essence_card.gd`.

## Module (ComboPart)
- `combo_parts`: REIHE (`ComboRows`, 0 = die seltenste) → `ComboRows.SLOTS` Plätze. Lesen über `parts_of(row)`; die Wertung bekommt `scoring_parts()` und fragt mit der Kombination, `ComboPartEffects.chip(combo_parts, key)` schlägt deren Reihe nach.
- Weg: `stash_part` → `pending_parts` → `install_pending_part_at`, Umstecken `move_part`. Auf dem ZWILLING (gleiche id und Stufe unter III) verschmilzt beides zu einem NEUEN Exemplar am Ziel, Zählstände addiert, nichts geht verloren (`merge_result` fragt vorab, `merge_targets` nennt alle Plätze); ein anderes belegtes Fach tauscht. Ein Paket-Modul (`from_pack`) und ein bei vollem Brett im Schwarzmarkt gekauftes (`from_secret_full`) VERLIEREN das verdrängte. `module_keeps` zählt die erlaubten Einbauten, auch einen verschmelzenden; der Rest verfällt (`last_lapsed_parts`).
- Platz hat ein Modul, das einen freien Steckplatz ODER einen Zwilling findet (`can_place`, gerechnet in `ComboRows.room_of`/`claim`; wartende belegen ihren schon). Danach richten sich Topf, Wetten und Schwarzmarkt; dieser verkauft bei vollem Brett nur im Bearbeitungs-Fenster (`secret_part_blocked(offer, editable)`).
- Eine Wertung zündet nur die Module ihrer eigenen Reihe. `CIRCUIT_ENERGY` zahlt nur die Parallelschaltung, der Reihe nach, ohne Energie bleibt sie dunkel.
- Die Kopplung läßt jedes andere Modul ihrer Reihe einmal mehr zählen, je Reihe wirkt höchstens eine (`weight`, `weighted`); `part_count` zählt weiter die Körper, nie die Stufen.
- Zahlen je Stufe stehen als Tabellen in `ComboPartEffects` (`at_level`), die Texte in `ComboPart.LEVEL_TEXTS`; ein Test hält beide gleich. `firing_mult` ist gebrochen (Lötpunkt II: 2,5).
- Tests: `test/unit/test_combo_rows.gd`, `test_combo_merge.gd`, `test_combo_parts.gd`, `test_combo_parts_wave2.gd`.

## Stempel und Prägung (docs/plan_block_brett.md, docs/plan_stempel_riegel.md)
- Die Bank trägt `bench_blocks()`: EINEN Block (`BENCH_BLOCKS`), den der Spieler wählt (`bench_block`, auf die Blockzahl geklemmt; ohne Würfel keiner = Fehler "row"). `choose_bench_block(k)` ist gesperrt ohne übrige Prägung und außerhalb der Blöcke, vor jeder weiteren also wieder frei, ein ausgesetzter Block ist wählbar; ein Wechsel meldet `press_changed`. `begin_stage` behält die Wahl und klemmt sie nur. Test `test_press_cards`.
- Das Brett: Spalte = Würfel des Blocks, Reihe = Seite nach `DieNet.LINE`. Gültig ist ein Brett-Eintrag nur, wo der Bank-Block Würfel trägt (`_bench_width`). Gebucht wird über `CardStamping.apply_board(dice, stamp, col, row, cell, turns, terms)`, `terms` kommt aus `GameRun.card_stamp_terms()`; eine Lage neben dem Brett oder auf leerem Sitz bucht nichts.
- Folge INNERHALB eines Stempels: Werte und Materialien Zelle für Zelle → Faktor und Verdoppler → Operatoren (Spiegel, Raster, Prisma) → Pfeile. So vervielfacht ein Faktor schon die neuen Augen, und der Pfeil hebt auf das Ergebnis.
- Pfeil: zielt auf den Brett-Nachbarn, auch auf einem anderen Würfel, und HEBT nur (sonst `BossStamp.FIZZLE_LOW`); mit dem Lötkolben (`pointer_add`) addiert er. Spiegel: Gegenseite desselben Würfels. Material-Zelle (`apply_material`): fremdes Material wird samt Zellen-Stufe überschrieben; dasselbe hebt um eins, wenn die Zelle mindestens die Stufe der Seite trägt und die Seite unter III liegt, sonst `FIZZLE_LEVEL`. Prisma trägt das Material samt Stufe. Was verpufft, meldet seinen Grund als `FIZZLE_*`.
- Plan-Eintrag: `{uid, seat, col, row, cell, turns, die, block}`, `seat` ist `PRESS_SEAT_BOARD`, `PRESS_SEAT_SOUL` oder `PRESS_SEAT_CLAMP` (Katalysator). Essenz: `die` ist ihr Pool-Index, `block` das Brett (0; fehlt es, das Brett ihres Blocks). `press_plan_error(plan, discharge)` nennt den Grund als Schlüssel, `press_preview(plan)` rechnet je Brett Kopien (`boards`), `press_cards(plan, rng, discharge)` bucht alles oder nichts: Brett → Essenzen. Jeder Schritt trägt `board` und `shot` (die Lage). Der Code rechnet über `BENCH_BLOCKS` Bretter, im Spiel ist es eines.
- Stempel dürfen sich überlappen; jeder wirkt auf den Stand, den der vorige hinterließ. Die Reihenfolge im Plan ist also eine Spielentscheidung.
- Kosten: auf dem Brett 1 Ladung; eine Essenz brennt immer aus, auch mit Zwinge.
- ENTLADEN ist der Schalter `discharge` von `press_plan_error`/`press_cards` für die GANZE Prägung, nur mit dem Entlader (sonst `"no_discharge"`): jeder Stempel nimmt ALLE Ladungen und prägt `discharge_shots` mal an zufälliger gültiger Stelle; die Lage im Plan zählt nicht. Kosten `discharge_cost(plan)` = 1 Energie je Stempel (zu wenig: `"energy"`, nichts gebucht). Essenzen, Katalysatoren und Sonderstempel lehnt `discharge_refusal` ab. Die Zahlen und Zufälle (Kondensator, Restladung, Rückgewinnung, Überschlag, Nachglühen, Nachzündung, Flächenbrand, Überspannung) rechnet allein `ExpansionRig` (Abschnitt „Entlader“); Treffer außerhalb der Bank tragen `board` −1 und `block`, Nachglühen zählt `DieDefinition.discharge_hits`.
- Höchstens `PRESS_READERS` Einträge; Essenz und Erdungsklemme zählen mit.
- `presses_left`: `OPENING_PRESSES` im Eröffnungsladen, nach dem Kampf eine je geschlagenem Boss, mit `begin_stage` 0. Die Erdungsklemme prägt, ohne eine zu verbrauchen. Während der Etappe ist die Werkstatt zu (Fehler `"closed"`), auch für die Klemme.
- Tests: `test/unit/test_block_board.gd`, `test/unit/test_card_stamping.gd`, `test/unit/test_press_cards.gd`.

## Lager
- `owned_packs` steht immer sortiert (`_type_key`: Sorte, Inhalt, häufigstes Material; Essenzen hinten). `_stash_pack` ist der EINE Weg hinein und vergibt `pack_uid`. An der uid hängt alles; Indizes brechen mit jeder Sortierung.
- Es faßt `STORE_CAPACITY`. Offene Karten- und Essenz-Wahlen reservieren je einen Platz (`store_reserved`, `store_free`, `store_full`).
- Voll: Käufe buchen nichts, Wetten sperrt es nicht. Eine freie Lieferung geht nie verloren, sie wartet in `store_waiting` und rückt über `_admit_waiting` nach (Signal `store_admitted`). Jeder Weg, der Karten entfernt, ruft `_admit_waiting`.
- Test: `test/unit/test_store_capacity.gd`.

## Die Etappe (docs/plan_etappe_drei_balken.md, Abschnitt 9)
- `Stage` hält drei Balken `{goal, points, filled, rewards[3], boss: {clause, goal, points, hands, combos, state, reward}}` und die Phase. `preview` und `assign` geben denselben Beleg `{bar, fight, points, before, after, added, wasted, sections, rewards, full, beaten, failed, won}`; gebucht werden Löhne nur in `GameRun`. Boss-Zustände: `dormant` → `waiting` (Balken voll) → `standing` (gerufen) → `beaten` oder `escaped` (All in verfehlt, oder er stand beim Sieg noch). Überschuß verfällt, INF füllt genau bis zum Ziel.
- Ablauf in `GameRun`: `begin_stage(rng)` (Laden schließt, alles gewürfelt) → je Hand `choose_block` → erster Wurf (`note_throw` setzt `hand_open`) → `book_hand` → `assign_points(balken)` → irgendwann `call_bosses()` → Hände mit Boss-Index → steht keiner mehr oder ist keine Hand übrig, zieht `_conclude` das Urteil: mit einem besiegten Boss `_win_stage` (genau einmal, `last_win`) → Laden bis zum nächsten `begin_stage`. `stage == null` heißt Eröffnungsladen.
- `book_hand(points, key, boss, rng)`: in den Balken warten die Punkte (`pending_points`), solange sperren sie Wurf, Blockwahl und Ruf; ist nur ein Balken offen, gehen sie sofort dorthin; 0 Punkte warten nie. Im Kampf MUSS der Boss genannt sein und bekommt sie gleich.
- Löhne: jeder Abschnitt EIN Stück `{item}` als Beute in den Topf (`pot.add_loot`, im Fumble-Risiko bis zum Nehmen; Arten `SECTION_KINDS`, Seltenheit `SECTION_WEIGHTS`), je besiegtem Boss `BOSS_MONEY` und sein Stück, gleich gebucht über `_book_items`. Alle Stücke haben die Form von `PotPrize`. Was noch verdient werden kann (`promised_pieces()`), zählt in `room_of` als vergeben.
- Ziel `stage_goal(n)`: `BASE_GOAL`, je Etappe × (1 + `stage_growth(n)`), gerundet wird nur das Ergebnis (`GOAL_ROUNDING`). Nach `STAGE_COUNT` Etappen `victory_pending()`: `begin_stage` geht erst nach `enter_endless()`; jede Endlos-Etappe legt `ENDLESS_GROWTH_STEP` auf das Wachstum.
- Konditionen gelten NUR beim Werten einer Hand für ihren Boss: `boss_score_ctx(i)` (Parität, Drossel) wird erst dort in den ctx gemischt, nie in Erkennung, Auswahl oder Fumble-Prüfung. Benutzte Kombinationen führt jeder Boss selbst. `DealClause.find` liefert geteilte Instanzen: nie verändern.
- Verloren (`Stage.lost_reason`): keine Hand mehr und kein Boss besiegt (`no_bar`, `no_boss`), oder der letzte Boss entkam mit All in und keiner fiel. Auch ein Fumble mit der letzten Hand kann gewinnen (`book_fumble` → `win`). `points_needed` und `needed_per_hand` meinen den leichtesten Boss. Solange Punkte warten, steht das Urteil aus.
- `shop_open()` sperrt außerhalb des Ladens Käufe, Schwarzmarkt und Prägung.
- Ansichten lesen allein `stage_state()`: `{phase ("shop", "bars", "fight", "won", "lost"), number, count, endless, victory, goal, bars, uses_left, uses_per_block, chosen_block, hands_left, hands_taken, hand_open, pending_points, waiting, standing, targets, secured (ein Boss ist besiegt), can_call, points_needed, needed_per_hand, average_hand, margin, lost_reason, presses_left, bosses_beaten}`; je Balken `{points, goal, section_size, sections_filled, rewards: [{item, label, paid, …}], boss: {clause: {id, name, tag, text}, goal, points, state, reward, money}}`. `preview_assign(i, points)` gibt `{receipt, state, lost_reason}` nach einer Zuteilung, ohne zu buchen.
- Tests: `test_stage.gd`, `test_stage_run.gd`, `test_shop_tier.gd`; Helfer `test/stage_drive.gd` stellt Etappen ohne Würfel.

## Der Topf (`Pot`, `PotPrize`, docs/plan_gems.md, docs/plan_topf_beute.md)
- Der Topf hält Gems als Stückzahl je Stückelung (`pot.gems`, Schlüssel aus `Pot.DENOMS`); `total()` ist ihre ZAHL, `value()` ihr Wert. Was einzahlt, zahlt WERT (`deposit_value`, `add_value`), `split` stückelt ihn: Größe 94/5/1 (`SIZE_WEIGHTS`), darin die Farbe (`COLOR_WEIGHTS`), kein Stück über `value / MAX_PIECE_SHARE`, sonst das nächstkleinere; die Summe stimmt immer genau, 5000 nie. `fuse` tauscht von unten nach oben (`FUSES`), bis `total() ≤ GEM_CAP`; nur dort entsteht die 5000. Was den Wert zählt (Live-System je `Patch.LIVE_GEMS_PER_PERCENT`, Archiv), zählt den Wert; was zerstört (Fumble, Backup, Cold Storage), zieht Stücke (`shatter`).
- `round_cleared_income()` zahlt einmal je gewonnener Etappe den Wartungsvertrag (scene_root bzw. `RoundEngine.finish`, Beleg `cleared_income`).
- EINE Preisleiter (`PotPrize.TIERS`, `PRICES`): je Seltenheit ein Topf-Preis, der Hand-Preis ist `HAND_RATE` davon. `counts(worth)` gibt den Wert von oben nach unten aus (Stückzahl je Stufe, oben zuerst; Rest `rest_of`); dieselbe Rechnung zeigt `pot_state()["counts"]`. `next_gap(worth)` nennt die Stufe mit dem kleinsten Abstand (`pot_state()["next_gap"]` in echten Gems, auch unter Snapshot).
- **Sofortgewinn** (`minted`): `pay_hand_gems(points)` rechnet `hand_value` = max(`GEM_MIN`, rund(`GEM_SCALE`·log10(1 + `GEM_K`·r) × `hand_gem_gain` (1 + Inkrement, im Kampf `FIGHT_GEM_WEIGHT`) × Zufall 1 ± `GEM_JITTER`)), r = Punkte / EIN Abschnitt (`section_size()`), gleich, wer sie bekommt, gedeckelt `RATIO_CAP`. Erreicht er einen Hand-Preis (`hand_tier`), wird mit `MINT_CHANCE` (static var, Tests stellen sie zurück) EIN Stück der höchsten bezahlten Stufe gewürfelt und als BEUTE nach `pot.loot` gelegt; vom Rest behalten die Anteil-Wetten ihren Teil (`taxed`), eingezahlt wird, was bleibt. Beleg `{value (eingezahlt), added, fused, hand, loot, minted, taxed}`. Keine Grenze je Etappe.
- **Ein Stück** (`roll_piece(run, tier, rng)`: `{kind, tier, pack | part | charm | amount}`) würfelt seine Art nach `TYPE_WEIGHTS` über die Arten, die gehen (`room_of`, `type_open`): Module nur, wo sie Platz finden (frei oder Zwilling), Charms (nur legendär) nur in freie Projektoren, Essenzen nur ungehaltene dieser Seltenheit; was als Beute liegt, als Gewinn oder Einsatz in einer laufenden Wette steckt oder im selben Wurf gegriffen wurde, zählt als belegt bzw. gehalten. Die Powerbank gibt es nur in ihrer einen Seltenheit (`GameRun.POWERBANK_RARITY`) und nur, solange der Speicher eine Reihe trägt. Energie (`ENERGY_AMOUNTS`) nur, wenn sie samt liegender ganz in den Speicher paßt. Stempel und Geld (`MONEY_AMOUNTS`, als Chips) gehen immer; unter „Zahlen“ ist ab Selten `SPECIAL_SHARE` ein Sonderstempel dieser Seltenheit (`special_stamp`). Legendäre Module gibt es nur im Schwarzmarkt, der Topf greift sie dort. Jedes Stück trägt genau die Seltenheit seiner Stufe.
- **Nach dem Kampf**: `_win_stage` würfelt `pot_prizes` (`PotPrize.roll` über den Wert samt Snapshot), das gezeigte Stück ist das gebuchte. `take_pot()` (ohne Wahl) bucht Beute UND Gewinne atomar und leert die Gems ganz: was die Preise übriglassen, verfällt ohne Gegenwert (`expired` je Stückelung, auf den echten Wert zurückgerechnet; `left` sein Wert); Stempel und Essenzen über `_stash_pack` (voll: `store_waiting`), Module als `from_pot` nach `pending_parts` (alle werden gesteckt, nie verworfen; ein verdrängtes wird der nächste Einbau), Charms über `_grant_charm`; was keinen Platz mehr findet, zahlt seinen Ladenpreis als Geld; Chips werden Geld; Powerbanks bauen den Speicher aus, BEVOR die Energie hineingeht (Überlauf verfällt; voll ausgebaut zahlen sie die Energie ihrer Stufe). Projektoren gibt es nur als Boss-Lohn (am Höchststand ihr Preis). `begin_stage` nimmt einen noch offenen Topf selbst. Das Live-System sperrt die Gems (`rig.pot_locked`, keine Gewinne, die Gewinntafel bleibt dunkel) und leert sie zur neuen Etappe (`last_leg_pot_cleared`), die Beute bleibt liegen und geht nach dem Boss an den Spieler.
- Die Anzeige liest `pot_state()` (`loot`, `prizes`, `counts`, `take_value`, `next_gap`, `fumbles`, `next_fumble`, …). Tests `test/unit/test_pot.gd`, `test/unit/test_pot_prize.gd`.

## Expansions, GEPARKT (`ExpansionRig`, Plan-Entscheidungen in docs/plan_apparate_und_topf_bau.md, Abschnitt A)
- `ExpansionRig.ENABLED` (static var, `false`): nichts davon liegt aus, wird gewählt oder gezeigt; Tests schalten ein und stellen zurück. „Runde“ meint hier die Etappe. Ohne Gegenstück in den Etappen sind Freigabe (Aufschub) sowie Fallback und Puffer (Punktverlust beim Fumble); das Archiv findet zu Etappenbeginn einen leeren Topf.
- `GameRun.rig` besitzt höchstens `ExpansionRig.MAX_OWNED` Expansions samt Hand-, Runden- und Laufzustand. Fakten kommen als Parameter; gleiche Patches addieren sich (`sum`).
- Aufruf-Folge (Spiel UND `RoundEngine`, siehe deren Kopf): Rundenbeginn `rig.begin_round` (in `begin_stage`), dann die Ansage (`announce`, `call_pending`, `choose_monochrome`); je Hand `begin_hand` → Wurf `note_throw` → fehlgeschlagener Neuwurf `resolve_failed_reroll` → Nehmen `roll_hand_chance` (`CTX_RIG_PLAN`) und `note_take`; Etappenende `round_end_rig_income`, `round_cleared_income`, dann `take_pot`; neue Etappe `rig.new_leg`. Fakten der Wertung: `gems` (Wert des Topfs).
- In der Wertung stehen Expansions ganz hinten: nach den statischen Charms die additiven Schritte (`hand_steps`), dann die Schluß-Faktoren (`final_steps`), dann die EINE Rundung. Shader wächst die Kombination VOR der Wertung, Runtime und Rekursion ändern die Zahl der Auslösungen in der Würfelphase.
- ÜBERSPANNUNG: eine Entladung merkt den Bank-Block in `sit_out_next`; `begin_stage` macht ihn zu `sit_out_block` (`sitting_out_block()`, `sitting_out_dice()`): er hat diese Etappe keine Einsätze.
- Wahl nach der Etappe (`stage_choice_kind`): bis `EXPANSION_STAGES` (= `MAX_OWNED`) `expansion_offers` → `take_expansion`; nach `PATCH_STAGE` drei Patches ab `BOSS_PATCH_RARITY` ohne Firmware (`rig.roll_boss_patches`), nach `FIRMWARE_STAGE` die Firmware, beide in `firmware_offers` → `take_firmware(index, slot)` (gratis). Gekauft wird im Patch-Feld über `buy_patch(patch, price, slot)`; ist die Expansion voll, nennt `slot` den Patch, der weicht. Das Feld liest `expansion_field_state()`.
- Tests: `test/unit/test_expansion_rig.gd`, `test/unit/test_expansion_rig_dice.gd`, `test/unit/test_rig_hooks.gd`, `test/unit/test_expansion_catalog.gd`.

## Energie und Schwarzmarkt
- Der Speicher beginnt mit `START_ENERGY_ROWS` Reihen und wächst in ganzen Reihen (`ENERGY_ROW`, `storage_rows`, Powerbanks) bis `ENERGY_CAP_LIMIT`. Überlauf verfällt immer.
- `add_energy` bucht zuerst, ihr Licht bucht nie; was über den Deckel geht, meldet sie zurück.
- `secret_stock` hat `secret_bays()` Einträge: `SECRET_BAYS` (zwei), nach dem ersten gewonnenen Kampf dazu das Boss-Fach (`_open_boss_bay`: zuerst ein Projektor, außer einer liegt schon aus oder alle Ports sind belegt; danach ein Fach wie jedes); jedes Fach würfelt der Reihe nach Projektor (nie bei vollen Ports), Powerbank (nur solange `powerbank_price()` ≥ 0), Charm (selten oder legendär, Preis `SECRET_CHARM_PRICES`; kein Charm ist garantiert), Essenz-Paket „Hinterzimmer“, sonst Sonderbestand (ein Modul, ein Katalysator oder eine starke Gravur-Karte). Projektor, Powerbank, Charm und Paket liegen nie unverkauft in zwei Fächern (`_secret_listed`); nie ein leeres.
- Das gezeigte Stück ist das gekaufte: gewürfelt wird beim Auslegen. `secret_offer_price` ist die einzige Preisquelle; `reroll_secret_offer(index)` würfelt genau ein Fach neu, auch ein verkauftes.
- Chancen wie `secret_projector_chance`, `secret_powerbank_chance` und `secret_charm_chance` sind `static var`, damit Tests sie festhalten; wer sie setzt, stellt sie danach zurück.
- Charm-Plätze sind Projektoren: `charm_capacity()` = `projectors` (`START_PROJECTORS` bis `MAX_PROJECTORS`). Ohne freien Platz kein Kauf, geprüft VOR dem Zahlen.
- Test: `test/unit/test_secret_shop.gd`.

## Pakete und Laden
- Jedes Paket zeigt `PackChoice.OPTIONS` und erlaubt `PackChoice.PICKS`. `purchase_card_pack` (Karten- und Essenz-Pakete) zahlt und öffnet im selben Zug in `pending_pack_choices`; mehrere warten und öffnen nacheinander. `confirm_pack_choice` bucht die Wahl, `reshuffle_pack_choice` mischt einmal je Paket für Energie neu.
- `purchase_module_pack` legt die Optionen nach `pending_parts` und erlaubt einen Einbau (`module_keeps`). `purchase_pack` kauft eine einzelne Sonder-Karte.
- Das Regal hat feste Bahnen (`SHOP_PACK_LANES`: Zahlen, Material oder Sonder nach `CardPack.EXTRA_WEIGHTS`, Essenzen, Module). `ShopStock.roll(run)` würfelt es für Spiel UND Simulator; ohne Expansions steht auf dem Platz des Patch-Felds ein vierter Charm (`shop_charm_slots`); was ausliegen darf, sagt überall `offerable_charms()` (ohne Standuhr, ohne Wetten auch ohne Quotenblatt); die Folge der Zufalls-Aufrufe ist Teil der Regel, sonst ändern gleiche Seeds ihr Ergebnis. Ab `SHOP_SPECIAL_TIER` kann ein Sonderposten das Paket der zweiten Bahn ersetzen.
- Preise laufen allein über `ShopStock.pack_price` und `ShopStock.charm_price` → `GameRun.shop_price`.
- Tests: `test/unit/test_shop_stock.gd`, `test/unit/test_pack_choice.gd`, `test/unit/test_card_pack.gd`, `test/unit/test_module_pack.gd`.

## Nebenwetten, GEPARKT (SideBet, docs/plan_wetten_aus_dem_topf.md)
- `SideBet.ENABLED` (static var, `false`): keine Auslage, kein Setzen; Tests schalten ein und stellen zurück. „Runde“ meint hier die Etappe.
- Eine Wette lebt vom Topf: Einsatz sind Gems, ein genanntes Stück Beute oder ein Anteil jeder Hand; der Gewinn ist ein fertiges `PotPrize`-Stück (`prize`), das gezeigte ist das gebuchte. `TEMPLATES` hält nur Bedingung, Quote und Freischalt-Stufe.
- `roll_offers(count, tier, quota, run, rng)` würfelt Einsatz und Gewinn aus dem Stand des Topfs: die Stufe einer Gem-Wette ist die höchste, deren Einsatz (`gem_price`: Topf-Preis / Quote) in `STAKE_SHARE` des Gesamtwerts und in die Gems paßt (`gem_tier`); liegt Beute, ist genau eine Beute-Wette dabei (`stake_loot`); reichen die Gems für keine Gem-Wette, liegt mindestens eine Anteil-Wette aus. Alle Angebote teilen sich einen `room`; ein Charm liegt höchstens einmal aus und steht dann vorn (`_charm_first`), denn nur über der obersten Fassung ist Platz für eine Diskette.
- Punktziele skalieren aus `quota` (ein Abschnitt der Etappe) und sind ab dem Auslegen eingefroren.
- `place_side_bet` nimmt den Einsatz sofort aus dem Topf (`Pot.withdraw` wechselt ein zu großes Gem, Beleg `paid_gems`; `take_loot`): kein Fumble trifft ihn, kein Gem wird zweimal gesetzt. Anteil-Wetten kosten beim Setzen nichts und behalten je Hand `tax_of` von dem, was sie einzahlt, zusammen höchstens alles.
- `resolve_side_bets` steht vor `take_pot`: Gewinn, zurückkehrender Einsatz (`returns_stake`) und je Quotenblatt ein frisches Stück derselben Stufe gehen nach `pot.loot` (`awarded`, der Gewinn zuerst). Verloren oder Runde nicht geschafft: der Einsatz ist fort.
- Jede Runde spielt alle Blöcke: Bedingungen dürfen nie an weniger Händen oder Grubenwürfeln hängen, sonst lohnt der Fumble. Kombinationen zählen GENAU (`COMBO` diese Kategorie, `COMBO_COUNT` genau so oft, nie „oder besser“); `dice_scored` zählt die GEWERTETEN Würfel (mitgewählte Nieten zählen nicht). Genaue Zahlen und `clean` (Fumble verliert) entscheidet erst das Rundenende (`decides_early`).
- Tests: `test/unit/test_side_bet.gd`, `test/unit/test_bet_reward_cards.gd`.

## Simulator: RoundEngine und ShopStock (docs/plan_balance_simulator.md)
- `RoundEngine` spielt eine Etappe ohne Tisch und ist das Vorbild für Wurf, Fumble, Nehmen, Zuteilen, Kampf und Etappenende in `scene_root`. Das Spiel läuft NICHT über sie: wer dort eine Buchung der Hand ändert, zieht sie hier und in der Tabelle nach, sonst mißt der Simulator ein anderes Spiel.
- Ablauf: `begin_stage()` → `choose_block(k)` → `throw(keep)` → `take(slots, boss)` → `assign(i)`, solange `run.pending_points` stehen → `call_bosses()` → Hände mit Boss → `finish()` → `take_pot()`. `preview(slots, boss)` wertet ohne Buchung, mit `boss` unter SEINER Kondition; wertet eine Hand für ihn nicht, bringt sie 0 und ist verbraucht.
- Was im Spiel die Zeremonie bucht (Zündungs-Geld, Etappenende-Charms), buchen hier `_book_take_ceremony` und `_book_stage_end_charms`. `finish` zahlt auch den Wartungsvertrag (`cleared_income`). Prägung und Beute-Verlust folgen aus `pay_hand_gems` und `book_fumble`.
- Der Wurf ist ein Zufalls-Index je Würfel aus dem GLOBALEN Generator, ein Lauf also über `seed(n)` wiederholbar, solange ein Faden spielt.
- `tools/sim/` spielt dieselben Etappen über `RoundEngine`: `sim_run.gd` fragt den Bot je Hand nach Block (`pick_block`), Balken (`pick_bar`), Ruf (`wants_call`) und Boss (`pick_boss`), Antworten der Bots in `sim_bot_*.gd`. Im Protokoll heißt die Etappe weiter `round` (report.py, ablate.py). Einstieg `sim_main.gd`, Pakete `batch.py`. Tests: `test/unit/test_round_engine.gd`, `test/unit/test_stage_effects.gd`, `test/unit/test_sim_run.gd` (winzige gesäte Läufe, keine Messung).

## Große Augenzahlen
Ab `FaceValue.BIG_FROM` schreibt eine Seite zweiteilig: groß die Kombinationsziffer, klein die Größe. Das ist die einzige Quelle für alle Anzeigen (`DieFaceDisplay.write_value`, `DieNetView.write_value`). Test: `test/unit/test_face_value.gd`.

## Extending content
- **Charm, Essenz, Gravur**: id-`const`, Fabrikmethode und Eintrag in `all()` in `data/`, die Wirkung in der passenden `*_effects.gd` über dieselbe id. Eine Registrierung gibt es nicht. Asset-Dateiname = id.
- **Charm**: erst entscheiden, wo er hingehört (oben, „Wo ein Charm hingehört“). Betrifft er Laden, Preis, Fumble oder Etappenende: Hook in `CharmEffects`, Aufruf in `GameRun`, `scene_root` UND `RoundEngine`.
- **Essenz**: ab `Essence.Rarity.RARE` braucht sie genau EINEN Charm in `Charm.ESSENCE_REQUIREMENT`; derselbe Eintrag sperrt den Charm, solange seine Essenz nicht im Pool liegt (`Charm.offerable`, `pool_essence_ids`). Test: `test/unit/test_charm.gd`.
- **Material**: id in `DieMaterial`, Wirkung je Stufe in `MaterialEffects`, Oberfläche je Stufe im Seiten-Shader (`DieMaterial.LOOKS`).
- **Modul**: `ComboPart` (Phase, Rarität, Preis) und Wirkung in `ComboPartEffects`; eine neue Phase gehört in beide Wertungs-Läufe.
- **Boss-Kondition**: id, Fabrik und `all()` in `DealClause`, die Wirkung als Abfrage in `Stage`. Kann ihr das Ziel fehlen, einen Fall in `GameRun.clause_offerable`.
- **Patch**: Eintrag in `Patch.CATALOG` (Expansion, Name, `values` je Seltenheit, Satz mit `{v}`), Zeichen in `Patch.glyph_lines`, die Wirkung über `sum(id)` bzw. `firmware(id)` im passenden Hook von `ExpansionRig`; eine Firmware braucht `firmware: true` und ggf. `ABOLISHED_BY`. Lexikon und Feld lesen den Katalog von selbst.
- **Expansion**: id in `Expansion.IDS`, `NAMES`, `RULES`, Zeichen `expansion_<id>` in `Patch.glyph_lines`, Modell `assets/models/expansions/expansion_<id>.glb`, die Regel in `ExpansionRig` (Angebot `offers`, Hooks) und, wo sie die Wertung berührt, in beiden Wertungs-Läufen.
- **Nebenwette**: Eintrag in `SideBet.TEMPLATES`; eine neue Bedingung braucht ihren Fall in `evaluate`, `live_state`, `progress_fraction`, `stand` (gezählter Stand), `short_goal` (drei Wörter für die Fassung) und `goal_parts`, dazu ihren Zähler in `RoundEngine.side_bet_stats` und `scene_root._side_bet_stats`.
- **Neuer Wertungs-Schritt**: in alle gespiegelten Läufe, in `RoundLog.flatten` und mit einem Test, der Schrittliste und `score_category` vergleicht.
