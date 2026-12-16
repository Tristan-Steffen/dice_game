# scripts/core/ — pure Logik ohne Nodes: Wertung, Effekte, `GameRun`, Simulator

`core/` kennt nur sich selbst und `data/`. Zahlen stehen in den genannten Konstanten; hier stehen die Regeln.

## Klassen
- `GameRun`: der ganze Laufzustand (Geld, Energie, 30 Würfel in `owned_pool`, Charms, Stempel in `owned_packs`, Module, Wetten, Klauseln, Schaltungen, Station) und JEDE Buchung. Views ändern nur über seine Methoden, er meldet über Signale.
- `DiceScoring`: Erkennung und Wertung. `CharmEffects`, `MaterialEffects`, `EssenceEffects`, `RuneEffects`, `ComboPartEffects`: die Wirkungen, statisch und über die id verteilt. `EtchingEffects` hält nur `MIN_FACE_VALUE`.
- `ScoreBreakdown`: dieselbe Wertung als Schrittliste für die Zähl-Zeremonie. `RoundLog`: die Chronik der Runde; `flatten` macht daraus einen Schritt je Auslösung, jeder mit eigenen After-Ständen, damit der Rückblick auch rückwärts springen kann.
- `CardStamping`: die EINE Buchung eines Stempels oder einer Seele auf Würfel.
- `PackChoice`: ein geöffnetes Paket. `DiceOffer`: alle Seelen-Würfe (`roll_essence`, `roll_soul_cards`, `soul_options`, `bet_soul_rarity`). `ShopStock`: das Regal der Theke. `SideBet`: eine Nebenwette.
- `RoundEngine`: eine Runde ohne Tisch. `RerollOdds`: die Fumble-Chance eines Neuwurfs. `FaceValue`: Darstellung großer Augenzahlen. `GameSettings`: Lautstärken, Vollbild, Tempo und Jukebox in `user://settings.cfg`.

## Grundregeln von GameRun
- Ungültig heißt: nichts gebucht (leeres Dictionary, `null`, `false` oder −1 zurück). Jede Buchung ist atomar und liegt VOR dem Licht.
- Jede Änderung an einem Pool-Würfel meldet sich über das EINE Signal `pool_changed` (von außen `note_pool_changed()`); `scene_root._on_pool_changed` ist der eine Auffrisch-Weg. Nie eine einzelne Ansicht flicken, sonst zeigen Vorrat und Bank verschiedene Würfel.
- Trays, Grube und Bank halten DIESELBE Instanz wie `owned_pool[i]`: Inhalt wird in die Instanz geschrieben, nie die Instanz ersetzt. An `get_instance_id()` hängen der Phosphor-Speicher und `die_scored_this_round`. Wer einen Würfel nur vorführt, ruft vorher `instantiate()`.
- `add_money` hebt EINNAHMEN mit `money_gain_factor()` (Happy Hour, Alles auf Rot). Was dort hebt, darf nicht zusätzlich in `round_payout_factor` stehen, sonst zählt es doppelt. `refund_money` nimmt eine AUSGABE zurück und geht am Faktor vorbei, sonst machte die Happy Hour aus jedem Kauf Gewinn.
- `progress_tier()` folgt allein der Rundenzahl (`tier_for_round`, `ROUNDS_PER_TIER`, `TIER_MAX`). Daran hängen Charm-Rarität, Güte-Gewichte, Sonderposten und Wett-Auslage.
- `apply_round_start_charms()` läuft NACH der Unterschrift, denn Drossel und Rampenlicht brauchen die unterschriebenen Klauseln; es setzt auch Prägung, Station und Paket-Zähler zurück.
- `advance_round()` läuft nur nach einer geschafften Runde, beim Schließen des Ladens: Historie, `round_scores`, der Blind wächst; am Aktwechsel enden die Akt-Schaltungen und die neue Karte fällt. Der Laden gehört also noch zur Runde davor.
- `charm_ids()` löst Totems auf ihr Vorbild auf; wer einen Charm am Dock ANZEIGT, rechnet die Position über `charm_slots()` um.

## Vorrat und Blöcke (docs/plan_bloecke_neuwurf.md)
- Sitz i gehört Block i / `BLOCK_SIZE`; Hand k spielt `hand_block(k)`, `round_blocks()` ist der Stapel der Runde. Die Klausel Kurzarbeit läßt `short_time_blocks()` hinten ruhen.
- `swap_pool(a, b)` tauscht nur INNERHALB eines Blocks, `swap_blocks` ändert die Spielreihenfolge; beide melden EIN `pool_changed`. Getauscht werden die Instanzen, der Würfelzustand reist mit. Spielen ändert die Ordnung nie.
- Der erste Wurf wirft den ganzen Block, ein Neuwurf die ungehaltenen Würfel DESSELBEN Blocks, beliebig oft. Erst am Hand-Ende (Nehmen oder Fumble) geht der Block in die Ablage.
- Ein Block darf kleiner als sechs sein: die Plätze werden gepolstert, erkannt wird nur, was liegt.
- Die Runde endet bei vollem Überladungs-Rahmen, am Hand-Deckel (`max_hands_this_round`) oder mit leerem Stapel; ab der ersten Stufe darf der Spieler sie selbst beenden.
- Die Phönixfeder (erster Fumble) und der Bumerang (erste genommene Hand) hängen den gespielten Block hinten wieder an den Stapel, je einmal je Runde.
- Tests: `test/unit/test_blocks.gd`, `test/unit/test_round_engine.gd`.

## Erkennung und Hand-Wahl
- `best_hand` geht `HAND_PRIORITY` von oben durch und nimmt die ERSTE zutreffende, nicht gedrosselte Kategorie. Es gibt KEINEN Punktvergleich. Ohne Treffer ist es `NO_HAND` mit 0 Punkten.
- Kombinationsziffer ist Wert % 10 (`_digit`); für die Punkte zählt der volle Wert.
- Straßen laufen auf dem Ziffernring 0–9 mit beliebigem Start und Umlauf. Die Zahnlücke (`CharmEffects.straight_gap_allowed`) erlaubt genau ein Loch, ein volles Fenster gewinnt. Darum reist `charm_ids` durch die ganze Erkennung.
- Der Joker (Polarlicht; `wild_slot`, `wild_value`) nimmt den HÖCHSTEN Wert von 6 bis 1, der die Kategorie trägt. Er gilt nur in der Erkennung und erst hinter dem Paritätsfilter, denn der urteilt über die aufgedruckte Zahl.
- Parität (`CTX_PARITY`) filtert VOR der Erkennung (`legal_indices`); keine Essenz und kein Charm hebt sie auf, auch nicht Krypton oder Vollzähler. Die Indizes danach müssen auf echte Plätze zurückgerechnet sein, sonst feuern Materialien am falschen Würfel.
- Drossel (`CTX_THROTTLED`): die Kategorie wertet nicht, die Hand rutscht auf die nächste.
- `participating` (Kombination) ist nicht `scored` (gewertet): Vollzähler und Nebenschluss (`CTX_SHUNTED`) weiten `scored` auf alle legalen Würfel, Krypton nimmt sich selbst dazu. Geweitet wird auf einer KOPIE, sonst wächst `participating` mit. Kombinations-Charms und Zauberkarte lesen `participating`.
- `scene_root._hand_slots` und `RoundEngine._hand_slots` nehmen dieselben Würfel auch ungewählt auf; wer die eine ändert, ändert die andere.

## Fumble-Regel
- `DiceScoring.is_strictly_better` fragt `options_beat` auf `hand_options` (alle zutreffenden, ungedrosselten Kategorien, ranghöchste zuerst; Eintrag 0 ist `best_hand`).
- Ein Neuwurf ist SICHER, wenn die neue Lage mehr als 0 Punkte wertet UND eines gilt: vorher lag nichts Wertbares, ihre ranghöchste Kombination steht höher, oder ihr `top_score` ist größer als der alte — auch durch eine tiefere Kombination. Sonst Fumble. Gleichstand ist ein Fumble.
- Verglichen wird über ALLE liegenden Würfel, die alte Lage mit ihrem eigenen `old_ctx` (in `scene_root` die Schnappschüsse `pre_reroll_values`, `pre_reroll_runes` usw.). Wer einen Würfel-Schlüssel in den ctx nimmt, schnappt ihn dort mit.
- Verzeihen, in dieser Folge: Anker, Löschgas, Schornsteinfeger, Ankerklausel, Flickenteppich. Löschgas und Flickenteppich nur einmal je HAND, sonst wäre sie unverlierbar; Schornsteinfeger und Ankerklausel einmal je Runde.
- `note_fumble(volcanic)` ist die eine Buchung: Zähler für Runde, Akt und Lauf, Aschewolke, Nachbrenner scharf, Hitzestau (zerstört ein Modul), Trostpreis-Energie, Schmerzensgeld. Ohne Klausel oder Charm kostet ein Fumble nur die Hand.
- `RerollOdds` rechnet die angezeigte Chance mit derselben Regel: bis `EXACT_LIMIT` Ausgänge vollständig, sonst `SAMPLES` Stichproben, in Scheiben je Bild. Es nimmt den ctx des LIEGENDEN Wurfs und zählt Löschgas und Flickenteppich nicht mit.
- Tests: `test/unit/test_dice_scoring.gd`, `test/unit/test_reroll_odds.gd`.

## Scoring trigger order, NO exceptions

### Gezeigte Werte
`shown_values` legt drei Stufen übereinander: Verwandlungs-Kette der Charms (`CharmEffects.transform_value`: 1→6, 2→3, 3→4, 4→5, 5→6, 7 und 9→8; aufsteigend und idempotent) → Schutzgeld-Aufschlag (`shown_by_charms`; NICHT idempotent, darum genau einmal) → Essenz-Linse (Wasserstoff). `DiceScoring.shown_value` beantwortet allein „was zeigt dieser Würfel“. `best_hand` und `score_category` bekommen ROHE Werte; auf den rohen läuft auch der Wertwandel.

### Die Reihenfolge
1. **Kombination**: (`points_for` + Kombi-Wachstum) × `CharmEffects.combo_factor` (Dreifacher Boden, NUR die Basispunkte); Mult = `mult_for` + Wachstum.
2. **Kombi-Module**, Steckplatz für Steckplatz über die Brücken-Kette (`chain_keys` → `chain_steps`).
3. **Würfelphase** in `trigger_order`, Würfel für Würfel: Phosphor-Speicher, dann seine Würfel-Trigger, je Trigger alle Seiten-Zündungen und dahinter das Röntgen-Glied.
4. **Krit-Module** (`chain_crit_steps`), jedes Teil ein eigener Schlag.
5. **Statische Charms** strikt in Dock-Reihenfolge, Boni UND Krits an ihrer Position. Darum ist die Ordnung am Dock eine Spielentscheidung.
6. **EINE Rundung** am Schluß: `ceili(Basis × max(1, Mult))`, Basis nie unter 0. Anlaufzeit halbiert die erste Hand erst danach.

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
- Würfel-Achse: der Essenz-Faktor (der EINZIGE Faktor, `activation_factor_of`; bei geborgten Seelen das Maximum, nie das Produkt) plus Echo-Kammer (Kopf), Rücklicht (Schluß), Sechserpack, Zauberkarte, die Module Relais, Endstufe, Parallelschaltung und Überstunden (`ComboPartEffects.die_retriggers`) und `EssenceEffects.extra_activations`.
- Seiten-Achse: 1 + Retrigger-Charms (`retrigger_count`, am VERWANDELTEN Wert) + Echo-Runen.
- Jeder Aufrufer reicht ALLE Parameter; ein vergessener fällt still auf seine Vorgabe.
- Das Manometer (`essence_repeat_count`) wiederholt nur, was die SEELE tut (Krit, Geld, Wachstum, Glied), nie den Würfel.

### Glieder
Einzige Quelle ist das Röntgenlicht (`essence_link_faces`, `CTX_ESSENCE_LINKS`): je Würfel-Trigger einmal die Gegenseite, hinter dessen Zündungen. Ein Glied bringt eigenen Wert, eigenes Material samt Zustand und die würfelgebundenen Charms samt Krits, aber nie Retrigger, Runen-Zündung, Erkennung, Miasma oder Radon. Ein Schild auf der Glied-Seite mindert ihren Schwund.

### Wo ein Charm hingehört
- **würfelgebunden** (`die_charm_base_at`, `die_charm_mult_at`, `die_charm_target_mult_at`, `die_charm_crit_at`): feuert mit seinem Würfel, je Zündung erneut. Der gezählte Wert kommt als `value_override`; Ziel- und Mengenbezüge bleiben an den liegenden Werten.
- **statisch** (`charm_base_bonus_at`, `charm_mult_bonus_at`, `charm_crit_at`): einmal, an seiner Dock-Position.
- **braucht er, was VORHER gezählt wurde**: ein Akkumulator in beiden Wertungs-Läufen (Muster `cascade_mult`); die Charm-Hooks selbst sind zustandslos.
- **schreibt er dauerhaft nach der Hand**: ans Ende von `apply_take_effects` (Muster Gleichrichter), hinter alles Wachsen und Schrumpfen; dort greift kein Schutz.
- **Gebühr**: reitet auf dem Schritt des Charms (`charm_fee_at`) und wird auf das vorhandene Geld geklemmt.
- **Rundenende**: ein Fall in `scene_root._play_round_end_charm_ceremony` UND in `RoundEngine._book_round_end_charms`, in Dock-Reihenfolge, die Beträge einmal vorab gerechnet.

Jeder Krit ist ein eigener Schlag (`crit_steps`), nie ein zusammengefaßtes Produkt: Ozon, Grubengas und Trinkgeldglas zählen einzelne Schläge. Ein Faktor von genau ×1 ist keiner.

### Der ctx
- Schlüssel sind die `CTX_*`-Konstanten in `DiceScoring` und `CharmEffects`, nie nackte Strings: ein Tippfehler fiele sonst still auf die Vorgabe zurück.
- Würfelgebundene Schlüssel müssen in `scene_root._score_ctx_for_slots` UND `RoundEngine.score_ctx_for` auf die Auswahl umgeschlüsselt werden, sonst urteilt die Vorschau still über falsche Würfel.
- Die Schrittliste rechnet in Auswahl-Indizes; `RoundEngine.remap_breakdown_to_slots` setzt sie auf echte Plätze zurück. Ein neues Feld mit Würfel-Index gehört dort hinein.

## Nehmen: die Buchungsfolge
`RoundEngine.take` zeigt sie ohne Zeremonie, `scene_root` geht denselben Weg:
1. Schrittliste bauen und das Zündungs-Geld anheften (`plan_activation_money`, `attach_activation_money`), mit dem Stand VOR jeder Buchung.
2. `book_combo_scored` (Zählwerk, Schwingkreis, Nachbrenner, Münzprüfer) und `book_part_energy`.
3. Hand zählen, Gebühr je Hand (`hand_fee`), Lohn je Hand (`hand_wage`), Wettsteuer (`tax_side_bets`).
4. Die Beträge der Zeremonie: je Würfel Abzocke (`scored_die_fee`), Straßenmusiker und Zündungs-Geld, je Charm Gebühr, Rampenlicht und Trinkgeld.
5. `apply_take_effects` schreibt die Würfel; danach Phosphor, Runen (`book_take_runes`), verbrannte Energie, Kupfer-Energie, `note_pool_changed`, Geld des Zuges.
6. `note_hand_taken`, Block in die Ablage (oder per Bumerang zurück auf den Stapel), Rundenende prüfen.

`TakeReport.money` wird gebucht; `activation_money` und `tip_money` sind dort nur GEMELDET, weil die Zeremonie sie zahlt. Beides zu buchen zahlte doppelt.

## Materialien
- Zustand je Seite in `DieDefinition.levels` (ohne, unveredelt, veredelt; `DieMaterial.MAX_LEVEL`). `set_face_material` beginnt unveredelt, `dope` ist der einzige Weg zur Veredelung; Runen bleiben dabei liegen.
- Bernstein: feste Basis plus die Augen seiner Seite; veredelt zählen die Augen mit Faktor. Rubin: Mult; veredelt Krit. Glas: Augen als Mult; veredelt ein Krit, der mit den Augen wächst; schrumpft in beiden Zuständen prozentual.
- Knochen: die Seite wächst fest; veredelt prozentual mit Mindestschritt. Gold: Geld je Zündung; veredelt mehr je weiterer Gold-Seite des Würfels. Kupfer: Energie je Zündung. Zahlen: Konstanten in `MaterialEffects`.
- Stütz-Charms legen einen AUFSCHLAG auf ein Material, nie einen Faktor. Der Härteofen verdoppelt nur die Auszahlung, nie den Schwund.
- Material-Krits fallen in der Würfelphase; die additive Vorschau `mult_bonus` kennt sie darum nicht.
- Tests: `test/unit/test_material_effects.gd`, `test/unit/test_copper.gd`.

## Runen
- Echo, Schild und Ernte (`Rune`) wirken nur auf der oben liegenden Seite. Echo gibt eine Seiten-Auslösung; Schild mindert den Augen-Verlust; Ernte läßt die genommene Kombination einmal je Zug wachsen (`combo_growth`, gebucht von `book_take_runes`). Der Stichel verdoppelt alle.
- `loss_shield` (Schild und Stickstoff, stapelnd) mindert jeden Augen-VERLUST der eigenen Seite, nie einen Gewinn, nie was Miasma den Mitwürfeln gibt, nie den Gleichrichter.
- Eine Seite trägt eine Rune; ein Vakuum-Würfel trägt zwei, mit Glasglocke drei (`rune_slots`, `extra_rune_slots`).
- Test: `test/unit/test_rune_effects.gd`.

## Seelen (Essenzen)
- Eine Seele gehört dem ganzen Würfel und wirkt, sobald er wertet. Auf Würfel kommt sie nur als Seelen-Karte an der Prägebank oder über die Seelenschmiede.
- Unikate im Besitz (`owned_essence_ids`, Würfel UND Karten) fallen nicht noch einmal. Schwarzmarkt-Seelen (nicht in `Essence.tradeable()`) zieht nur das Seelen-Paket „Hinterzimmer“.
- `DiceOffer.soul_pack_rarities`: Edel hebt je Karte mit einer Chance um eine Stufe, Royal garantiert eine ab episch, das Hinterzimmer würfelt ab selten; der Seelenmarkt hebt danach jede Karte, aber nur in Laden-Paketen.
- Quintessenz borgt die Seelen der anderen liegenden Würfel: kopiert wird allein in `effective_sets` (`UNCOPYABLE` bleibt außen vor), alle Hooks lesen fertige Mengen (`set_at`, die Funktionen auf `_of`), nie `essence_id` direkt.
- Der Phosphor-Speicher sammelt über den ganzen Lauf und leert sich nie; nur ein Seelentausch räumt ihn (`clear_essence_state`).
- Tscherenkow verbrennt je Schlag 1 Energie: beide Wertungs-Läufe führen den laufenden Rest, gebucht wird einmal aus `energy_spent` der Schrittliste.
- Knallgas hebt am Rundenende die Auszahlung der übrigen Würfel, die im Stapel HINTER ihm liegen (`leftover_die_payouts`).
- Einmal je ZUG statt je Zündung zahlen Zyanidgas und Schwarzlicht; die Sternschnuppe kritet nur an der ersten Zündung.
- Tests: `test/unit/test_essence_effects.gd`, `test/unit/test_essence_charms.gd`, `test/unit/test_essence_card.gd`.

## Module (ComboPart)
- `combo_parts`: Kombinations-Key → `SOCKETS_PER_COMBO` Plätze. Lesen über `parts_of`; die Wertung bekommt `scoring_parts()`, das die Klauseln Vollbestückung und Überstunden aufstempelt.
- Weg: `stash_part` → `pending_parts` → `install_pending_part_at`. Ein belegter Platz tauscht; ein Modul aus einem Paket (`from_pack`) VERLIERT das verdrängte, sonst kreiste es ewig. `module_keeps` zählt die erlaubten Einbauten, der Rest verfällt (`last_lapsed_parts`). Umstecken: `move_part`.
- Brücken (`chain_keys`): die Querbrücke zündet die Kombination rechts, die Längsbrücke die darunter, jede höchstens einmal; gedrosselte leiten nicht. Jede Brücke kostet `CIRCUIT_ENERGY`; was übrig bleibt, speist die Parallelschaltungen der Reihe nach. Ohne Energie bleibt das Teil dunkel.
- Die Kopplung läßt jedes andere Modul ihres Chips einmal mehr zählen (`weight`, `weighted`); `part_count` zählt weiter die Körper.
- Die Sperrdiode schützt ihren Chip vor Drossel und Zerstörung.
- `CLUSTER_COLUMNS` spiegelt `TableScreen.CLUSTER_COLUMNS`, weil `core/` nicht in `table/` greift; ein Test hält beide gleich.
- Tests: `test/unit/test_combo_parts.gd`, `test/unit/test_combo_parts_wave2.gd`.

## Stempel und Prägung (docs/plan_block_brett.md, docs/plan_stempel_riegel.md)
- Das Brett: Spalte = Würfel des Blocks, Reihe = Seite nach `DieNet.LINE`. Gebucht wird über `CardStamping.apply_board(dice, stamp, col, row, cell, turns, terms)`, `terms` kommt aus `GameRun.card_stamp_terms()`; eine Lage neben dem Brett oder auf leerem Sitz bucht nichts.
- Folge INNERHALB eines Stempels: Werte, Materialien, Runen und Veredelung Zelle für Zelle → Faktor und Verdoppler → Operatoren (Spiegel, Raster, Prisma) → Pfeile. So vervielfacht ein Faktor schon die neuen Augen, und der Pfeil hebt auf das Ergebnis.
- Pfeil: zielt auf den Brett-Nachbarn, auch auf einem anderen Würfel, und HEBT nur (sonst `BossStamp.FIZZLE_LOW`); mit dem Lötkolben (`pointer_add`) addiert er. Spiegel: Gegenseite desselben Würfels. Dasselbe Material noch einmal veredelt. Was verpufft, meldet seinen Grund als `FIZZLE_*`.
- Plan-Eintrag: `{uid, seat, col, row, cell, turns, die}`, `seat` ist `PRESS_SEAT_BOARD`, `PRESS_SEAT_SOUL` oder `PRESS_SEAT_DOCK`. `press_plan_error` nennt den Grund als Schlüssel, `press_preview` rechnet Brett und Seelen auf Kopien, `press_cards` bucht alles oder nichts: Brett → Seelen → Entlader.
- Stempel dürfen sich überlappen; jeder wirkt auf den Stand, den der vorige hinterließ. Die Reihenfolge im Plan ist also eine Spielentscheidung.
- Kosten: auf dem Brett 1 Ladung; eine Seele brennt immer aus, auch mit Zwinge; Entladen nimmt ALLE Ladungen und Energie (`discharge_cost`) und stempelt Ladungen zum Quadrat mal (`discharge_shots`) an zufälliger gültiger Stelle im Block.
- Höchstens `PRESS_READERS` Einträge; Seele und Erdungsklemme zählen mit, Entlader-Stempel nicht (dort `PRESS_DOCK_SLOTS`). Entladen geht nur mit der Station Entlader.
- Eine Prägung je Runde (`press_limit`, `press_allowed`). Die Erdungsklemme prägt, ohne sie zu verbrauchen, auch wenn sie schon verbraucht ist. Die Werkstattsperre sperrt alles.
- Tests: `test/unit/test_block_board.gd`, `test/unit/test_card_stamping.gd`, `test/unit/test_press_cards.gd`.

## Lager
- `owned_packs` steht immer sortiert (`_type_key`: Sorte, Inhalt, häufigstes Material bzw. Rune; Seelen hinten). `_stash_pack` ist der EINE Weg hinein und vergibt `pack_uid`. An der uid hängt alles; Indizes brechen mit jeder Sortierung.
- Es faßt `STORE_CAPACITY`. Offene Karten- und Seelen-Wahlen und laufende Wetten mit Karten-Lohn reservieren je einen Platz (`store_reserved`, `store_free`, `store_full`).
- Voll: Käufe und solche Wetten buchen nichts. Eine freie Lieferung geht nie verloren, sie wartet in `store_waiting` und rückt über `_admit_waiting` nach (Signal `store_admitted`). Jeder Weg, der Karten entfernt, ruft `_admit_waiting`.
- Test: `test/unit/test_store_capacity.gd`.

## Station der Werkstatt (docs/plan_stationen.md)
- `Station` (data/) ist das Gerät, `GameRun.station` das stehende. Gewählt wird es in `STATION_ROW` der Leiterbahn und bleibt bis zur nächsten Wahl dort.
- `station_preview(uids, arg)` ist rein, `station_book(uids, arg, rng)` bucht atomar, einmal je Runde. `arg` trägt bei der Formfräse `{cell, add}`, beim Wandler `{option}`, bei der Seelenschmiede `{die, option}`.
- Wandler und Seelenschmiede haben zwei Schritte: der erste würfelt, zahlt und gilt als Benutzung, der zweite wählt frei aus `station_options`; die Auswahl verfällt mit Rundenbeginn oder Stationswechsel.
- Der Entlader bucht nie selbst: er zahlt mit `press_cards` und verbraucht die Prägung.
- Veränderte Stempel behalten ihre uid, neue laufen durch `_stash_pack`. Kosten: `STATION_*`, `station_square_price`, `shred_energy`, `soulforge_price`.
- Tests: `test/unit/test_station.gd`, `test/unit/test_station_actions.gd`, `test/unit/test_station_welle5.gd`.

## Leiterbahn und Schaltungen (docs/plan_leiterbahn.md)
- `path_map` je Akt: `PATH_ROWS` Reihen (Reihe r = Runde r) × `PATH_LANES` Bahnen. Die Bahn ist die Klasse der Schaltung. Die Boss-Runde hat keine Reihe.
- Jeder Knoten führt geradeaus, dazu schräg mit `PATH_DIAGONAL_CHANCE`; Wege kreuzen nie. `STATION_ROW` trägt statt Schaltungen Stationen und führt nur geradeaus.
- `roll_path_map` würfelt die Stationen ZUERST, weil eine Schaltung aus `Circuit.NEEDS_STATION` (Überspannung) nur mit ihrer Station ausliegt. Je Karte jede Schaltung höchstens einmal, gelötete nie, höchstens `Circuit.MAX_COMBOS_PER_MAP` aus den Kombinations-Familien, je Kombination eine.
- Malus je Knoten: erst die Stufe nach `PATH_MALUS_WEIGHTS`, dann eine Klausel, die gerade ein Ziel hat (`_clause_offerable`).
- `take_path(lane)` prüft und bucht Malus, Schaltung und Station in einem Zug. Nach der Boss-Runde lötet `solder(row)` EINE Schaltung dauerhaft (`permanent_circuits`), die übrigen verfallen (`_end_akt_circuits`).
- Die Wirkung einer Schaltung ist EINE Abfrage `circuit_active(id)` in der passenden GameRun-Funktion, nie ein Zweig in `scene_root`; die Kombinations-Familien laufen über `scoring_combo_growth`.
- Ansichten lesen nur `path_view_state()`, `circuit_board_state()` und `path_calc`.
- Der Doppelblock steht in `Circuit.NOT_OFFERED`, weil der Ladestreifen Sitz und Stapel-Eintrag koppelt.
- Tests: `test/unit/test_path_map.gd`, `test/unit/test_circuits.gd`.

## Klauseln und Boss-Runde
- Klauseln kommen aus dem Malus eines Knotens und aus den drei Boss-Konditionen (`route_offers`, `take_route(index)`, jede mit eigener Seele `CARD_SOUL`). Die BONUS-Klauseln sind verdrahtet, liegen aber nirgends aus.
- `sign_clauses` ist der einzige Weg in `active_deals`. Ob eine Klausel WIRKT, sagt allein `_clause_active`, nie die Mitgliedschaft: Einträge bleiben bis `settle_block_deals` stehen. Reichweite (`_scope_reaches`): `INSTANT` nie, `ROUND` nur ihre Runde, `BLOCK` bis zum Aktende.
- Jede Wirkung ist eine Abfrage von `GameRun`, nie ein Zweig in `scene_root`. `DealClause.find` liefert geteilte Instanzen: nie verändern.
- Gebühren fallen an ihrem Auslöser: je Hand (`hand_fee`) beim Nehmen, je Würfel (`scored_die_fee`) in der Zählung, immer geklemmt auf das vorhandene Geld.
- Allrounder und Standardprotokoll lassen die Drossel mit jeder genommenen Hand wachsen (`note_hand_taken`); ein Neuwurf ohne wertbare Kategorie ist dann ein Fumble.
- Boss-Runde geschafft: `settle_block_deals`, dann `grant_stress_reward()` — eine Seelen-Karte, Auffüllen der verkauften Schwarzmarkt-Fächer, Löt-Wahl (`solder_pending`).
- Tests: `test/unit/test_new_deals.gd`, `test/unit/test_deal_reward.gd`, `test/unit/test_deal_clause_text.gd`.

## Blind, Überladung, Laufwerte
- `blind_value` ist ungerundet und wächst nur in `advance_round` (`blind_growth`); gerundet wird allein das Ziel (`floor_to_blind`, abwärts). Aufschläge, Pechsträhne und Galgenfrist wirken nur auf ihre Runde, in `effective_goal()`.
- Balken, Stufen und Sieg lesen IMMER `effective_goal()`. Die Vorschau (`blind_after_path`, `blind_after_offer`) ist dieselbe Rechnung.
- Eine Runde ist mit der ersten Stufe geschafft; Stufen zählt `stages_cleared`, der Rahmen ist `OVERCHARGE_STAGES`, Klauseln drehen über `max_overcharge_stages()`.
- `round_points` ist die EINE Quelle der Rundenpunkte. Die Laufwerte (`typical_score`, `score_growth`, `rounds_until_caught`) sind reine Abfragen aus `round_scores`.
- Tests: `test/unit/test_overcharge.gd`, `test/unit/test_run_values.gd`, `test/unit/test_progress_tier.gd`.

## Energie und Schwarzmarkt
- Der Speicher wächst in ganzen Reihen (`ENERGY_ROW`, `storage_rows`, Powerbanks) bis `ENERGY_CAP_LIMIT`. Überlauf verfällt immer.
- `energy_split(stages)` nimmt STUFEN, `add_energy` nimmt Energie. Stufen-Energie bucht die Auszahlungs-Zeremonie am Einschlag, ein Komet je STUFE mit `energy_per_stage()`; jede andere Quelle bucht zuerst, ihr Licht bucht nie.
- `secret_stock` hat immer drei Einträge: legendärer Charm, Sonderbestand, Wildcard (Powerbank, Seelen-Paket „Hinterzimmer“ oder Sonderbestand). Sonderbestand ist ein Modul, ein Katalysator oder eine starke Gravur-Karte. Auf einem der ersten beiden Fächer kann EIN Projektor liegen, nie zwei und nie bei vollen Ports. Nie zwei gleiche Angebote, nie ein leeres.
- Das gezeigte Stück ist das gekaufte: gewürfelt wird beim Auslegen. `secret_offer_price` ist die einzige Preisquelle; `reroll_secret_offer(index)` würfelt genau ein Fach neu, auch ein verkauftes.
- Chancen wie `secret_projector_chance` und `secret_powerbank_chance` sind `static var`, damit Tests sie festhalten; wer sie setzt, stellt sie danach zurück.
- Charm-Plätze sind Projektoren: `charm_capacity()` = `projectors` (`START_PROJECTORS` bis `MAX_PROJECTORS`). Ohne freien Platz kein Kauf, geprüft VOR dem Zahlen.
- Test: `test/unit/test_secret_shop.gd`.

## Pakete und Laden
- Jedes Paket zeigt `PackChoice.OPTIONS` und erlaubt `PackChoice.PICKS`. `purchase_card_pack` (Karten- und Seelen-Pakete) zahlt und öffnet im selben Zug in `pending_pack_choices`; mehrere warten und öffnen nacheinander. `confirm_pack_choice` bucht die Wahl, `reshuffle_pack_choice` mischt einmal je Paket für Energie neu.
- `purchase_module_pack` legt die Optionen nach `pending_parts` und erlaubt einen Einbau (`module_keeps`). `purchase_pack` kauft eine einzelne Sonder-Karte.
- Das Regal hat feste Bahnen (`SHOP_PACK_LANES`: Karten, Karten, Seelen, Module). `ShopStock.roll(run)` würfelt es für Spiel UND Simulator; die Folge der Zufalls-Aufrufe ist Teil der Regel, sonst ändern gleiche Seeds ihr Ergebnis. Ab `SHOP_SPECIAL_TIER` kann ein Sonderposten einen belegten Karten-Platz ersetzen.
- Preise laufen allein über `ShopStock.pack_price` und `ShopStock.charm_price` → `GameRun.shop_price`.
- Tests: `test/unit/test_shop_stock.gd`, `test/unit/test_pack_choice.gd`, `test/unit/test_card_pack.gd`, `test/unit/test_module_pack.gd`.

## Nebenwetten (SideBet)
- `TEMPLATES` hält die Vorlagen: Bedingung, Einsatz, Quote. Die WARE des Gewinns würfelt das Auslegen (`roll_reward` aus `WARES`), danach steht sie; `reward_cards` merkt sich die gewürfelten Karten, also zeigen Tresen und Abrechnung dasselbe Stück.
- Punktziele skalieren aus dem GESPEICHERTEN `round_goal`, nicht aus `effective_goal()`, und sind ab dem Auslegen eingefroren: eine später unterschriebene Klausel darf ein aufgedrucktes Ziel nicht verschieben.
- Gewinnwert = Einsatzwert × Quote, als Ware mal `WARE_BONUS` (`payout_value`). Ein Karten-Gewinn ist EIN Stück; Regal-Stempel sind dabei immer klein (`MAX_REWARD_TIER`), weil größere nicht in das Lesegerät des Tresens passen.
- Paket-Einsätze nennen Sorte und Größe aus dem BESITZ (`pack_stock`); ohne passenden Besitz liegt die Vorlage nicht aus. Verzehrt wird genau `stake_packs_for(bet)`.
- Steuerwetten kosten beim Setzen nichts und zahlen je Hand oder Würfel (`tax_side_bets`); reicht das Geld nicht, ist die Wette `voided`. `paid_money`, `paid_energy` und `paid_packs` merken das wirklich Gezahlte, die Rückversicherung gibt genau das zurück.
- Eine Überladungs-Wette liegt nur aus, wenn der Rahmen so viele Stufen hergibt. Eine nicht geschaffte Runde verliert jede Wette.
- `Payout.DICE_PACK` ist ein Seelen-Paket, `Payout.DIE` eine Seelen-Karte, trotz der Namen. Gewonnene Pakete öffnen nach dem Kassieren (`awarded_choice`).
- Tests: `test/unit/test_side_bet.gd`, `test/unit/test_bet_reward_cards.gd`.

## Simulator: RoundEngine und ShopStock (docs/plan_balance_simulator.md)
- `RoundEngine` spielt eine Runde ohne Tisch und spiegelt Wurf, Fumble, Nehmen und Rundenende von `scene_root`; die Zuordnung steht im Plan. Das Spiel läuft NICHT über sie: wer dort eine Buchung der Hand ändert, zieht sie hier und in der Tabelle nach, sonst mißt der Simulator ein anderes Spiel.
- Ablauf: `sign_path` bzw. `sign_deal` → `throw(keep)` → `take(slots)` → `finish_round()`. `finish_round` ruft `advance_round` bewußt nicht, das kommt nach dem Laden. `preview(slots)` wertet ohne Buchung.
- Was im Spiel die Zeremonie bucht (Zündungs-Geld, Stufen-Energie samt Goldader, Rundenende-Charms), buchen hier `_book_take_ceremony`, `_book_bank_discharge` und `_book_round_end_charms`.
- Der Wurf ist ein Zufalls-Index je Würfel aus dem GLOBALEN Generator, ein Lauf also über `seed(n)` wiederholbar, solange ein Faden spielt.
- Bots, Läufe und Bericht: `tools/sim/sim_main.gd`, `tools/sim/batch.py`, `tools/sim/report.py`. Tests: `test/unit/test_round_engine.gd`, `test/unit/test_sim_run.gd`.

## Große Augenzahlen
Ab `FaceValue.BIG_FROM` schreibt eine Seite zweiteilig: groß die Kombinationsziffer, klein die Größe. Das ist die einzige Quelle für alle Anzeigen (`DieFaceDisplay.write_value`, `DieNetView.write_value`). Test: `test/unit/test_face_value.gd`.

## Extending content
- **Charm, Essenz, Rune, Gravur**: id-`const`, Fabrikmethode und Eintrag in `all()` in `data/`, die Wirkung in der passenden `*_effects.gd` über dieselbe id. Eine Registrierung gibt es nicht. Asset-Dateiname = id.
- **Charm**: erst entscheiden, wo er hingehört (oben, „Wo ein Charm hingehört“). Betrifft er Laden, Preis, Fumble oder Rundenende: Hook in `CharmEffects`, Aufruf in `GameRun`, `scene_root` UND `RoundEngine`. `Charm.NOT_OFFERED` hält einen Charm im Katalog, aber aus jeder Auslage.
- **Essenz**: ab `Essence.Rarity.RARE` braucht sie genau EINEN Charm in `Charm.ESSENCE_REQUIREMENT`; derselbe Eintrag sperrt den Charm, solange seine Seele nicht im Pool liegt (`Charm.offerable`, `pool_essence_ids`). Test: `test/unit/test_charm.gd`.
- **Material**: Wirkung in `MaterialEffects`, für beide Zustände.
- **Modul**: `ComboPart` (Phase, Rarität, Preis) und Wirkung in `ComboPartEffects`; eine neue Phase gehört in beide Wertungs-Läufe.
- **Klausel**: id, Fabrik und `all()` in `DealClause` (Stufe, Scope, Tags), die Wirkung als Abfrage in `GameRun`. Kann ihr das Ziel fehlen, einen Fall in `_clause_offerable`. Bonus-Zahlen laufen über `deal_bonus_factor()` und `DealClause.text_for`; einen Nachlaß zweimal anwenden, nie verdoppeln.
- **Schaltung**: `Circuit.all()` und EINE `circuit_active`-Abfrage.
- **Station**: `Station.all()`, Vorschau und Buchung in `station_preview` und `station_book`.
- **Nebenwette**: Eintrag in `SideBet.TEMPLATES`; eine neue Bedingung braucht ihren Fall in `evaluate`, `live_state`, `progress_fraction`, `status_label` und `goal_parts`, dazu ihren Zähler in `RoundEngine.side_bet_stats` und `scene_root._side_bet_stats`.
- **Neuer Wertungs-Schritt**: in alle gespiegelten Läufe, in `RoundLog.flatten` und mit einem Test, der Schrittliste und `score_category` vergleicht.
