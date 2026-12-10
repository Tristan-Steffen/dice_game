# Plan: SEELEN-KARTEN statt Würfel, Deals zahlen KARTEN

Spieler-Entscheid 2026-12-10. Löst Welle B von `docs/plan_paket_tausch.md` ab (Tausch-Angebote); Welle A daraus (Glück raus, Pakete 3 / 1) bleibt und ist Voraussetzung. Stand des Arbeitsbaums: beide Wellen liegen uncommittet darin.

## 1. Ziel

Der Spieler entscheidet nie mehr, welcher Würfel geht.

- **Der Vorrat sind 30 Würfel, den ganzen Lauf lang.** Kein Würfel kommt dazu, keiner geht. Ein Würfel ist, was der Spieler auf ihn geprägt hat: Augen, Material, Runen und seine SEELE.
- **Seelen sind KARTEN.** Eine Seelen-Karte liegt im Sonderbestand des Magazins, kommt wie jede Karte auf eine Scheibe der Walze und gibt EINEM Würfel der Bank ihre Seele.
- **Würfel kauft man nicht mehr.** Würfel-Pakete werden Seelen-Pakete (3 Seelen-Karten, wähle 1), der Schwarzmarkt verkauft statt eines Essenzwürfels ein teures Seelen-Paket mit guten Seelen, Nebenwetten zahlen Seelen-Karten.
- **Ein Deal zahlt seinen Stempel als KARTE.** Kein Boss-Würfel mehr: der Stempel des unterschriebenen Deals wird am Rundenende eine Karte mit Ladungen und fliegt ins Magazin. Die Boss-Runde zahlt eine Seelen-Karte.
- **Jeder Würfel darf bearbeitet werden**, wie heute: die Grenze ist die EINE Prägung je Runde auf EINEN Block. Der Werkblock-Gedanke ist verworfen.

## 2. Entscheide

| Thema | Entscheid |
|---|---|
| Vorrat | fest 30 Würfel; `pending_dice`, Ausgabefach und der ZWANG sterben |
| Seelen-Karte | Sonderbestand (`Pack.SHELF_SPECIAL`), 1 Ladung, nur GENAU, Ziel ist ein ganzer Würfel |
| Seele auf beseeltem Würfel | die alte Seele ist verloren (die Vorschau sagt es vorher) |
| Würfel-Pakete | gestorben; an ihre Stelle tritt das Karten-Paket der Sorte SEELE |
| Schwarzmarkt | statt Essenzwürfel ein Seelen-Paket „Hinterzimmer“: ab selten, auch Schwarzmarkt-Seelen |
| Deal-Stempel | wird am Rundenende (Runde geschafft) eine Karte im Magazin |
| Wert eines Stempels | Stärke je Ladung × Ladungen; die Stufe gibt das Budget, die Ladungen teilen es |
| Boss-Runde | drei Boss-Konditionen, jede zeigt eine Seele; bestanden = diese Seelen-Karte |
| Tausch-Angebote (Welle B) | gestorben samt `DiceTrade` |

Zu prüfen durch den Spieler (von mir so gelesen, nicht ausdrücklich gesagt): die Deal-Karte kommt am RUNDENENDE, nicht schon bei der Unterschrift — der Deal ist das Risiko, die Karte der Lohn.

## 3. Regeln

### 3.1 Die Seelen-Karte (`Pack`, data/)
- `Pack.essence_card(essence_id)`: Sonderbestand, `essence_id` gesetzt, `stamp` null, `charges` = `charges_max` = 1, `blind_allowed()` falsch, `needs_placement()` wahr, neu `targets_die()` wahr (Ziel ist der Würfel, keine Seite, keine Drehung).
- Name = Name der Seele, `info_body` = ihre Wirkung, Seltenheit sichtbar. Preis nach Seltenheit (`ESSENCE_CARD_PRICES`, Vorgabe gewöhnlich 8, selten 14, episch 22, legendär 34).
- Magazin-Sortierung (`_type_key`): Seelen-Karten stehen im Sonderbestand hinter den übrigen Sonderkarten, nach Seltenheit, dann Id.
- Fläche der Karte: die ELEMENT-KACHEL der Seele (Kürzel und Ordnungszahl aus `Essence.SYMBOLS`) im Leuchten der Seele (`Essence.glow_for`), gebacken wie jede Kartenfläche (`StampNetOven`, `StampShapeView` bekommt den Fall „Seele“). Träger bleibt das Service-Modul.

### 3.2 Prägen mit Seele (`GameRun.press_cards`, `CardStamping`, core/)
- Plan-Eintrag einer Seelen-Scheibe: `{uid, mode: PRESS_PRECISE, die}` (ohne `face`/`cell`/`turns`). `press_plan_error` kennt die Gründe „Seele braucht einen Würfel“ und „Seelen-Karte nur genau“.
- Buchung in Scheiben-Reihenfolge wie jede Karte: `DieDefinition.set_essence(id)` ist der EINE Schreibweg (heute schreiben nur Fabriken das Feld). Der Schritt im Ergebnis nennt `{die, essence, replaced}`.
- Eine Seelen-Karte brennt IMMER aus: die Zwinge rettet sie nicht, die Blaupause wiederholt sie nicht (sonst stünde ein Unikat zweimal im Vorrat).
- Eine Seelen-Karte auf der Walze sperrt ENTLADEN wie jede Sonderkarte (`discharge_allowed`).
- Unikate: eine legendäre Seele liegt nicht mehr aus, sobald sie auf einem Würfel sitzt ODER als Karte im Magazin liegt (`owned_essence_ids()` zählt Karten mit).
- Laufzustand einer Seele am Würfel (z. B. Phosphoreszenz-Speicher, Runden-Marken) wird beim Überschreiben geleert.
- `press_preview` zeigt die neue Seele am Würfel; `RoundEngine` und der Simulator ziehen nach.

### 3.3 Das Seelen-Paket (`CardPack`, data/)
- Neue Sorte `CardPack.SORT_SOUL` („Seelen-Paket“): drei Seelen-Karten, wähle 1, ohne Dublette, nie ein Unikat doppelt. Neu mischen wie jedes Karten-Paket.
- Die Güte hebt die Seltenheit: Standard würfelt nach `DiceOffer.ESSENCE_RARITY_WEIGHTS`, Edel hebt jede Karte mit 50 % um eine Stufe, Royal garantiert eine Karte ab episch.
- Preise vorläufig wie das alte Seelen-Würfelpaket: 27 / 46 / 76.
- Laden: die Bahnen der Theke werden Karten, Karten, SEELEN, Module (`GameRun.LANE_DICE` → `LANE_SOULS`).
- Hülle: die bisherige SCHALE des Würfel-Pakets (drei Mulden), jetzt mit drei leuchtenden Kernen statt Würfeln; geöffnet verhält sie sich wie ein Karten-Paket (bricht auf, drei Karten fallen auf die Hub-Seite).
- `DicePack` (data/) stirbt samt Tests; Material- und Runen-Würfelpakete haben keinen Nachfolger.

### 3.4 Schwarzmarkt, Nebenwetten, Klauseln, Charms
- Schwarzmarkt: der Wildcard-Platz würfelt statt des Essenzwürfels (34 %) ein Seelen-Paket „Hinterzimmer“ (`CardPack.SORT_SOUL`, Merkmal `secret`): drei Karten ab selten, Schwarzmarkt-Seelen eingeschlossen, wähle 1. Preis `SECRET_SOUL_PACK_ENERGY` 6 Energie (vorläufig). Gekauft öffnet es sofort auf der Hub-Seite.
- Nebenwetten: `Payout.DIE` zahlt eine Seelen-Karte (Seltenheit nach dem Wert wie bisher `bet_soul_rarity`), `Payout.DICE_PACK` ein Seelen-Paket der besten bezahlbaren Güte.
- Klauseln: Seelenmarkt = Seelen-Pakete des Ladens eine Seltenheit höher; Seelenlos = der Laden führt diese Runde kein Seelen-Paket. Ihre Texte werden neu geschrieben.
- Charms, die gekaufte Würfel veredeln oder lesen (Gütesiegel und Verwandte), verlieren ihr Ziel: die Umsetzung listet jeden betroffenen Charm samt Vorschlag (neues Ziel oder streichen) im Bericht auf, statt still zu entscheiden.
- `DiceOffer` behält Vorlagen und `make_die` für den Start-Vorrat, `roll_essence` und `tier_face_factor`; `roll_pack_die`, `roll_bet_die`, `roll_reward_die`, `roll_offers` und die Paket-Chancen sterben.

### 3.5 Deals zahlen KARTEN
- Jede Deal-Karte der Auslage trägt statt `CARD_STAMP` eine fertige KARTE `CARD_REWARD` (ein `Pack` mit Stempel und Ladungen), gewürfelt beim Auslegen.
- **Der Wert rechnet die Ladungen mit.** `BossStamp.value()` = Summe der Zell-Werte (Vorgabe: Augen = ihr Betrag, Material 6, Rune 6, Veredelung 8, ×2 12, ×3 20, Pfeil 8). Kartenwert = `value()` × `CHARGE_FACTORS[Ladungen]` (1,0 / 1,7 / 2,3). Je Stufe ein BUDGET (Vorgabe Standard 5, Risiko 20, Knebel 45, die Augen-Anteile gehoben mit `DiceOffer.tier_face_factor(progress_tier())`) und Ladungs-Gewichte:

| Stufe | 1 Ladung | 2 Ladungen | 3 Ladungen |
|---|---|---|---|
| Standard | 80 | 20 | 0 |
| Risiko | 50 | 40 | 10 |
| Knebel | 25 | 40 | 35 |

  Erst fallen die Ladungen, dann wird der Stempel auf Budget ÷ Ladungs-Faktor gewürfelt (Formen und Sonder-Zellen nach den bestehenden `STAMP_RECIPES`, die Augen füllen den Rest). Ein Knebel-Stempel mit 3 Ladungen ist also je Schlag schwächer als einer mit 1, in der Summe aber mehr wert. Die Zahlen sind Vorgaben und werden im Simulator geeicht.
- **Die Sorte der Karte** folgt ihren Zellen: trägt sie Veredelung, Faktor, Pfeil oder Operator → Sonderbestand; sonst eine Rune → Runen; sonst ein Material → Material; sonst Zahlen. Die Veredelungs-Zelle ist immer erlaubt (`boss_has_undoped_material` stirbt).
- `take_route(index)` unterschreibt ohne Lage und merkt die Karte als `signed_reward`. Am Rundenende einer GESCHAFFTEN Runde bucht `grant_deal_reward()` sie über `grant_pack` (Buchung vor dem Licht), danach fliegt sie vom Hub ins Magazin (`scene_root._fly_pack_to_magazine`), vor dem Laden.
- Boss-Runde: `CARD_SOUL` bleibt die Anzeige; `grant_stress_reward()` gibt die Seelen-Karte dieser Seele statt eines Würfels.
- Gestorben: `boss_die`, `_new_boss_die`, `boss_die_changed`, `boss_die_state`, `boss_die_sum`, `_finished_boss_die`, `stamp_preview`, die `placements` in `route_view_state`, `BossStamp.placements`-Leser der Deals (die Lage-Rechnung `faces_for` bleibt, die Prägebank braucht sie).

## 4. Oberfläche

### 4.1 Prägebank
- Eine Seelen-Karte auf der Walze führt keinen Stempel-Geist, sondern den **Würfel-Geist**: die Bucht unter dem Zeiger leuchtet ringsum im Leuchten der Seele, die Fassung der Seele in der Bucht (`PressBenchBody`) zeigt die neue Kugel halb durchsichtig; ein Klick heftet an. `bay_state(slot)` meldet dafür `soul_ghost` und `soul_pin`.
- Der Info-Schirm zeigt beim Zeiger über der Bucht den Seelen-Vergleich (`DieCardView.show_compare`: JETZT gold, NEU grün); trägt der Würfel schon eine Seele, steht darunter rot „Ersetzt <Name>“.
- ERGEBNIS zeigt die neue Seele, ORIGINAL die alte. Beim Prägen: die Karte brennt aus, ein Lichtstrahl von der Scheibe in die Fassung, die Kugel der Seele zündet, die Kanten des Würfels nehmen ihr Leuchten an (der Moment ersetzt das Aufplatzen der Würfel-Schale).

### 4.2 Paket-Öffnung
- Es gibt nur noch die Karten-Öffnung im Hub. `PackChoiceView.MODE_DICE`, die Würfel-Buchten, der Vergleich mit dem Vorrat, Umleiten, `set_trades` und die Tausch-Tasten sterben; `AuslageBody` (nur noch Würfel-Sitze) stirbt samt den Löchern `PIT_AUSLAGE_SEAT0`.
- In scene_root sterben Aufplatzen und Fall der Würfel (`_open_dice_burst`, `_play_case_show`, `_burst_*`, `_drop_case_*`, `_case_*`), die Marken am Vorrat (`_sync_trade_marks`), der Würfel-Rahmen der Kamera (`_dice_opening_frame_px`) und das Anheften eines Vorrats-Würfels während einer Öffnung.
- Eine Seelen-Karte als Option zeigt ihre Kachel; die Auskunft nennt Wirkung und Seltenheit.

### 4.3 Deal-Wahl in der Grube
- `RouteChoiceView`: jede Deal-Karte zeigt ihre Belohnungs-Karte als echte Kartenfläche (`StampShapeView`, Form und Ladungs-Punkte) samt Zeile „3 Zellen · +10 Augen · Rubin · 2 Ladungen“ und dem Wort „nach der Runde“; Boss-Karten zeigen die Seelen-Kachel.
- Ein Klick wählt (Gold-Saum), die gewählte Karte zeigt an ihrem Fuß die Taste „Unterschreiben“. Die Hub-Seite BOSS-WÜRFEL (`DealDeskView`), ihr temporärer Kamera-Rahmen und die Ausnahme in *Sichtbar heißt bedienbar* sterben.
- Hub-Startseite: `BossDieView` stirbt; an seiner Stelle steht die Belohnung des laufenden Deals („Diese Runde: <Karte>“), die Runden-Leiter bleibt.

### 4.4 Was vom Tisch geht
- Das Ausgabefach (Schale), der ZWANG samt erzwungenem Raster (`_sync_forced_exchange`, `_exchange_forced`, `exchange_pending_die`, die Kopfzeile „Wohin mit X?“), die Prämien-Zeremonie des Boss-Würfels. Das RASTER als Ansicht (Doppelklick) bleibt; sein Zell-Tipp wählt nur noch.
- Im Schwarzmarkt liegt im Würfel-Fach die Schale des Seelen-Pakets.

## 5. Wellen

Jede Welle endet mit grüner Suite (einmal, am Ende), einem Boot und dem `Ignoring|Parse Error`-Grep; nichts wird committet.

**Welle 1 — Regeln (data/, core/, Tests, Simulator)**
1. Seelen-Karte, `set_essence`, Prägen mit Seele (3.1, 3.2).
2. Seelen-Paket, `DicePack` stirbt, Laden-Bahn, Schwarzmarkt, Nebenwetten, Klauseln (3.3, 3.4).
3. Deals zahlen Karten, Boss-Würfel stirbt, Wert-Modell (3.5).
4. Welle B zurückbauen: `DiceTrade`, `dice_trades`, `confirm_dice_trade`, `trade_reroute_cost`; `pending_dice`, `stash_die`, `exchange_pending_die`.
5. `RoundEngine`, `ShopStock`, `tools/sim/` nachziehen.

Die Oberfläche läuft nach Welle 1 nur so weit, wie sie die gestorbenen Wege nicht ruft; scene_root wird dafür an den Aufrufstellen stillgelegt, nicht umgebaut.

**Welle 2 — Tisch und Fenster (table/, ui/, scene_root)**
1. Prägebank: Würfel-Geist, Heftung, Vergleich, Zünd-Moment (4.1).
2. Paket-Öffnung nur noch Karten; Würfel-Öffnung, Aufplatzen und `AuslageBody` sterben (4.2).
3. Deal-Wahl mit Belohnungs-Karte und Taste, `DealDeskView`/`BossDieView` sterben, Flug der Deal-Karte am Rundenende (4.3).
4. Ausgabefach, Zwang und Boss-Zeremonie sterben; Seelen-Schale auf Theke und im Schwarzmarkt (4.4).
5. Sichtproben nach `E:/Generated Images/Fumble/seelen_karten_2026-12-10/`: Seelen-Karte im Magazin und auf der Walze, Würfel-Geist und Vergleich, gezündete Seele, Seelen-Paket offen, Deal-Wahl, Hub-Startseite.

**Welle 3 — Doku und Eichung**
1. CLAUDE.md-Dateien: neuer Punkt *Seelen sind KARTEN, der Vorrat ist fest* in der Wurzel, Sterbe-Vermerke für Boss-Würfel, Zwang, Ausgabefach, Würfel-Pakete, Tausch-Angebote.
2. Simulator-Lauf: Preise der Seelen-Karten und -Pakete, Budgets und Ladungs-Gewichte der Deals, Angebot an Zahlen-Karten (es kommen keine Würfel-Vorlagen mehr nach).

## 6. Tests
- `test/unit/test_essence_card.gd`: Karte je Seele, nur genau, eine Ladung, Sortierung, Unikat-Sperre über Karte und Würfel.
- `test/unit/test_press_cards.gd`: Seele prägen, überschreiben (alte fort, Laufzustand leer), Zwinge und Blaupause greifen nicht, Entladen gesperrt, Plan-Fehler.
- `test/unit/test_card_pack.gd`: Seelen-Paket 3 / 1, Güte hebt Seltenheit, Royal-Garantie, Hinterzimmer ab selten.
- `test/unit/test_deal_reward.gd` (ersetzt `test_boss_die.gd`): Wert-Modell (Budget je Stufe, Ladungs-Faktor, Knebel mit 3 Ladungen je Schlag schwächer und in Summe stärker), Sorte aus den Zellen, Gewähr erst am Rundenende einer geschafften Runde, Boss zahlt die gezeigte Seele.
- `test_secret_shop.gd`, `test_side_bet.gd`, `test_shop_stock.gd`, `test_new_deals.gd`: die neuen Waren und Klausel-Wirkungen.
- Integration: `test_press_bench_view.gd`/`test_press_bench_body.gd` (Würfel-Geist), `test_pack_choice_view.gd` (nur Karten), `test_route_choice_view.gd` (Belohnungs-Karte, Taste), `test_stamp_shape_view.gd` (Seelen-Fläche).
- Gelöscht: `test_dice_trade.gd`, `test_auslage_body.gd`, `test_deal_desk_view.gd`, `test_boss_die_view.gd`, die Würfel-Paket- und Zwang-Tests.

## 7. Offen
- Zeitpunkt der Deal-Karte (Rundenende, siehe Abschnitt 2) — Bestätigung durch den Spieler.
- Die Charms ohne Ziel aus 3.4 (Liste kommt aus Welle 1).
- Ob der Schwarzmarkt daneben auch EINZELNE Seelen-Karten verkaufen soll.
- Der freie Platz der Schale neben der Prägebank und des Boss-Würfels auf der Hub-Startseite.
- Balance: Seelen lassen sich jetzt gezielt setzen; Preise und Seltenheits-Gewichte sind vorläufig.

## 8. Lauf-Regeln für die Umsetzung
- Während der Arbeit nur einzelne Testskripte per `-gselect`; die volle Suite genau EINMAL am Ende der Welle, danach ein Boot (`--quit-after 200`).
- Jeder Godot-Lauf im Vordergrund mit Timeout und `--quit-after`, Sichtproben off-screen (`--position 4000,2400`); nie im Hintergrund. `--import` einmal nach dem Löschen/Anlegen globaler Klassen.
- Nach der Suite das Log auf `Ignoring|Parse Error` prüfen, bevor eine Zahl gemeldet wird.
- Kommentare kurz und deutsch; nichts committen.

## 9. Stand und Offenes
Stand 2026-12-10: Regeln, Fenster, Körper und `scene_root` sind umgebaut; die volle Suite ist grün (2955 Tests, 0 übersprungene Skripte), das Spiel bootet ohne Skriptfehler. Sichtproben `tools/godot_soul_card_probe.gd` → `E:/Generated Images/Fumble/seelen_karten_2026-12-10/`.
- Gebaut in `scene_root`: Deal-Wahl in der Grube (`route_selected` wählt, `route_signed` → `take_route(index)`), „Diese Runde“ am Hub (`_sync_round_reward`), Belohnungs-Karte und Boss-Seele am Rundenende gebucht und als Licht ins Magazin (`_fly_reward_cards`), Seelen-Geist und Zündung an der Bank (`_sync_bench_souls`, `_on_bench_soul_struck`), Vergleich im Info-Schirm, Seelen-Pakete aus Theke, Schwarzmarkt und Wette auf dem Karten-Weg.
- Nicht im Bild geprüft: der Flug der Deal-Karte am Rundenende, der Zünd-Blitz im Moment des Einschlags, der Kauf eines Seelen-Pakets im Schwarzmarkt, Wett-Gewinne (Seelen-Karte, Seelen-Paket). Der Vergleich im Info-Schirm ist per Test belegt, in der Sichtprobe nicht (off-screen klemmt der Zeiger).
- Offen: Gütesiegel, Mengenrabatt und Trickdieb-Manschette liegen nirgends mehr aus (`Charm.NOT_OFFERED`) — umbauen oder streichen; Zeitpunkt der Deal-Karte bestätigen; einzelne Seelen-Karten im Schwarzmarkt; Balance (Simulator-Lauf aus Welle 3 steht aus).
