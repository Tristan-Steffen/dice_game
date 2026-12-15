# Plan: Stempel sind RIEGEL (Steckplätze im Brett-Sockel)

Spieler-Entscheide 2026-12-14. **Umgesetzt** (Wellen 1–3, siehe 7). Entwurf: `tools/blender_stick_slot_mock.py`
(Variante `b_sockel`), Bilder `E:/Generated Images/Fumble/riegel_mock_2026-12-14/` (`runde3/b_sockel_*.png`
ist der gewählte Stand, dort noch mit Luft über den Fenstern — die fällt, siehe 2.2).

Anlaß: die Glas-Stempel im Maß 1 : 1 (`docs/plan_stempel_koerper.md`) lesen als Vorschau, nicht als Ding —
durchsichtig, dünn, ohne festen Umriß, ohne Sitz. Der Riegel ist wieder ein Körper fester Größe mit
Fassung; die Form zeigt das Brett selbst.

## 1. Was sich ändert

- **Körper:** jeder Stempel ist ein RIEGEL (Speicherriegel im Notebook-Maß), überall gleich groß:
  1,7 × 4,4 × 0,22 Welt, also schmaler als eine Brettzelle (1,92). Platine mit Goldfingern am Stecker-Ende,
  Deckel im Material der Sorte (Onyx-Lack, Quarz, Basalt, Platine), darauf die ANZEIGE: Form im Mini-Raster
  (bis 4 × 4), darunter EIN Wert („+2“, „RUB“, Futhark-Zeichen, „×2“), am freien Ende die Ladungs-Lampen und
  die Lichtkante in der Sortenfarbe.
- **EIN Wert je Riegel** (Regeländerung): alle Zellen einer Form tragen dieselbe Wirkung. Gemischte Stempel
  (Augen + Material + Pfeil in einer Form) gibt es nicht mehr.
- **DREI Riegel je Prägung** (Regeländerung): das Brett hat drei LESER. „Beliebig viele, solange sie passen“
  ist Geschichte; die drei dürfen sich weiter nicht überlappen.
- **Brett auf SOCKEL:** das 6 × 6-Brett steht rund 1,0 Welt über dem Deck. Seine Vorderseite ist um ein
  BAND tiefer, genau so tief wie die Leser-Fenster hoch sind; in der Front des Bands sitzen drei Schlitze.
- **Einstecken:** ein Riegel fährt tief unter das Brett wie die Diskette in den Projektor; nur 0,95 Welt
  (Lichtkante und Ladungen) schauen heraus. Das Fenster über seinem Schlitz zeigt Form und Wert.
- **Form auf dem Brett:** die getroffenen Seiten zeigen das Ergebnis in der Sortenfarbe, um die Form läuft
  der Umriß. Kein zweiter Körper und KEINE Leiterbahn vom Leser zur Form (Spieler-Entscheid): Farbe und
  Fenster genügen.
- **Lager:** eine SPEICHERBANK (Spieler-Wahl „A“ aus vier Entwürfen): 4 Reihen × 10 schräge Schlitze, 40
  gemeinsame Plätze für alle Sorten. Der Riegel steckt bis auf sein Ende im Tisch, das Fenster vor seinem Schlitz zeigt Form
  und Wert — dieselbe Sprache wie die Leser am Brett. Trägerplatten, Mulden nach Umriß, das Packen nach
  Form und das Rollen sind Geschichte. Das Lager faßt damit höchstens 40 Riegel (heute unbegrenzt).
- **Gestorben:** Glas-Stempel (`StampBody` in heutiger Gestalt), Federstifte (`PinGridBody`), die Wanne des
  Bretts, das DOCK rechts am Brett, die Tabletts 4 × 4 der Öffnung, die Stift-Raster in Theke und Sonder-Platz.

## 2. Maße und Aufbau (aus dem Entwurf, im Spiel nachzumessen)

### 2.1 Riegel
| Maß | Wert (Welt) |
|---|---|
| Breite × Länge × Dicke | 1,7 × 4,4 × 0,22 |
| Stecker (Goldfinger) | 0,4 tief |
| Schirm des Mini-Rasters | 1,44 × 1,44, Pixel-Teilung 0,33 |
| Wert | Schrifthöhe rund 0,86 |
| Ladungen | bis 3 Lampen, Radius 0,09, am freien Ende |
| Überstand eingesteckt | 0,95 |

### 2.2 Sockel und Band
- Sockelhöhe 1,0; Würfelplatten liegen bündig obenauf (keine Wanne mehr).
- Das BAND ist die Vorderkante des Sockels selbst: Tiefe = Fensterhöhe (0,96) plus die Stahllinie (zusammen
  rund 1,04). Die Fenster stoßen OBEN direkt an die Feldkante — kein Rahmenstreifen, keine Luft darüber.
  Gegenüber dem schlichten Sockel wächst die Front damit nur um rund 0,45 statt 1,3.
- Drei Leser auf Teilung 2,5, mittig unter dem Brett; Fenster je 2,1 × 0,96 (Mini-Form links, Wert rechts).
- Schlitz in der Bandfront, Lampe darüber in der Sortenfarbe (leer: dunkles Blau), davor eine kurze Lippe
  mit zwei Schienen (1,1 tief).
- Links und rechts der drei Fenster bleibt Band frei — Platz für den Entlade-Schlitz (siehe 5a).

### 2.3 Platz im Layout
Heute (1280 × 720): Bank 1394,5 × 585,7 Display-px ab x 3600,6 | y 1960,3, Brett 432 × 540, Dock 877,7 × 326,7.
Das Dock fällt weg und gibt rechts Fläche frei. Nach unten braucht das Brett Band (rund 39 px) plus Überstand
(rund 36 px). Unter den sechs Reihen liegt heute das Nummernschild (½ Zelle = 36 px); Vorschlag: das Schild
wandert an den Kopf der Spalte, das Band nimmt seinen Platz. Ob der Rest in die Fuge zum Streifen paßt,
wird in Welle 2 gemessen und mit `_place_workshop_strip` gewarnt.

### 2.4 Lager: die SPEICHERBANK
Entwurf `tools/blender_stick_store_mock.py` (`a_bank`), Bilder
`E:/Generated Images/Fumble/riegel_lager_mock_2026-12-14/a_bank_*.png`.

- Ein flaches Lack-Pult, 0,15 über dem Deck, rund 24,6 × 7,9 Welt (heutiges Lager: 48,8 × 9,7 — die Bank
  braucht etwa die halbe Breite; was mit dem freien Rest geschieht, wird in Welle 2 entschieden).
- 4 Reihen, Reihen-Teilung 1,85; je Reihe 10 Plätze auf Teilung 2,3. Die 40 Plätze sind GEMEINSAM
  (Spieler-Entscheid): keine Reihe gehört einer Sorte, die Sortenfarbe trägt jeder Platz selbst (Fenster,
  Lichtkante des Riegels). Die Reihen-Lichtlinie ist neutral, die Sorten-Namen am Rand fallen.
- Ein PLATZ von vorn nach hinten: Fenster 2,1 × 0,96 (Mini-Form links, Wert rechts, wie am Leser), dahinter
  das Maul des Schlitzes mit Stahlrand. Der Schlitz läuft 60° geneigt nach vorn-unten in den Tisch;
  heraus schauen 0,7 Welt des Riegels: Deckel-Ende mit Ladungs-Lampen und Lichtkante, zum Betrachter geneigt.
- Leerer Platz: dunkles Fenster, leeres Maul.
- Zeiger über einem Platz: der Riegel fährt auf 2,7 heraus und zeigt Deckel, Wert und Mini-Raster; er
  verdeckt dabei das Fenster der Reihe dahinter (im Entwurf zu sehen, hingenommen).
- Ein Riegel, der in einem Leser steckt, läßt seinen Platz leer (Fenster gedimmt, nicht dunkel).
- Ordnung: nach Sorte (Zahl, Material, Runen, Sonder), dann Listen-Ordnung, lückenlos von hinten links
  nach vorn rechts; leere Plätze stehen am Ende.
- Löcher im Tisch braucht die Bank nicht als Gruben: die Schlitze sind Durchbrüche im Pult, der versteckte
  Teil des Riegels wird am Pult abgeschnitten (kein sichtbarer Schacht).


## 3. Bedienung

1. Tipp auf einen Riegel im Lager → er fliegt im Trage-Bogen vor den nächsten freien Leser und gleitet
   hinein (Klick der Klammer, Fenster geht an). Sind alle drei belegt, verweigert das Lager (Hinweis).
2. Der zuletzt gesteckte ist AKTIV: sein GEIST (Umriß, gedimmt) folgt dem Zeiger über dem Brett, ungültig rot.
   Klick heftet an, Rechtsklick bzw. Rad dreht, ein weiterer Klick versetzt.
3. Tipp auf ein Fenster oder einen Überstand macht diesen Riegel aktiv; Rechtsklick darauf wirft ihn aus
   (er fährt heraus und fliegt heim).
4. PRÄGEN bucht zuerst (`press_cards`), dann spielt die Bank die Schläge wie heute; je verbrauchter Ladung
   erlischt eine Lampe am Überstand. Ausgebrannte Riegel fahren heraus und verglühen, übrige fliegen heim.
5. Seele: steckt in einem Leser, der Klick wählt die Würfel-Spalte, die Fassung über ihr zeigt den Geist.
   Erdungsklemme: steckt in einem Leser, ohne Lage.

Gesetz der Bewegung: Lager ⇄ Leser ist ein Spieler-Zug (Trage-Bogen), das Hineingleiten gehört dazu.
Bedienbar nur an der WERKSTATT-Station, wie heute.

## 4. Wellen

Jede Welle endet bootfähig und grün; gearbeitet wird mit `-gselect`, die volle Suite EINMAL am Ende der
Welle, Proben mit `--quit-after`, Godot nie im Hintergrund.

### Welle 1 · Regeln (data/, core/, Tests)
- `BossStamp.roll_card`: Form × EINE Wirkung (über `BossStamp.filled`); `CARD_RECIPES` entsprechend.
  Ein Test hält: jede gewürfelte Karte trägt in allen Zellen dieselbe Wirkung.
- `Pack.stamp_line` und die Info-Texte nennen Form, den EINEN Wert und die Ladungen.
- `GameRun`: `PRESS_READERS` 3 als Obergrenze ALLER Einträge eines Plans (Fehler `"readers"`);
  `PRESS_DOCK_SLOTS` richtet sich nach 5a. `press_fits`, `press_board_fields`, `press_preview`,
  `press_cards` bleiben in der Form `{uid, seat, col, row, cell, turns, die}`.
- Keine Eichung (Entscheid i). Lager-Obergrenze und Reservierung nach Entscheid f.
- Die alte Bank läuft weiter (sie legt nur noch höchstens drei).

### Welle 2 · Riegel, Prägebank, Lager (table/, ui/, scene_root)
- Neu `StampStick` (table/, `Node3D`): `setup(pack)`, `set_pack`, `set_state(LOOSE|PLUGGED)`, Trage-Bogen
  `arc_to`, `slide_to` (Hineingleiten), `burn_out()`, statisch `tint_of(pack)`; Maße als Konstanten.
  EINE Größe überall. Der EINE Schreiber der Ladungs-Lampen ist `set_pack`.
- `PressBenchView` (malt nichts): `reader_rect(k)`, `window_rect(k)`, `stub_rect(k)`, `reader_state(k)` →
  {uid, tint, cells, word, charges, active, pinned}, `plug(uid)`, `eject(k)`, `active()`;
  `ghost()`, `laid()`, `plan()` bleiben. Dock-Rects, `dock_held` und die Pin-Meldungen fallen.
- `PressBenchBody`: Sockel, Band, drei Leser (Schlitz, Lampe, Klammer, Lippe), Fenster-Inhalt;
  `seat(state, hard)` der EINE Schreiber, `settle_hard`. Tray-Wand, Dock und `PinGridBody` am Brett fallen.
- Erhöhung: Würfelplatten (`DieBloom` in der Spalte), Seelen-Kugeln und Platten-Abgleich
  (`_sync_bench_plates`, `_sync_bench_dice`) um die Sockelhöhe heben; der Zeiger mißt über dem Brett auf
  Sockelhöhe (`TableScreen.set_raised_floor`, wie an der Theke); Werkstatt-Weitsicht prüfen.
- `StampStoreView` (malt nichts): festes Raster 4 × 10; `slot_of(uid)` → {row, col}, `slot_rect`,
  `window_rect`, `stub_rect`, `slot_state(row, col)` → {uid, tint, cells, word, charges, away, hover},
  `slot_at(pixel)`, Signal `stamp_pressed(uid)` bleibt. `pack_layout`, Seiten, Rollen, Schieber und
  Platten-Meldungen fallen.
- `StampStoreBody`: Pult, Reihenlichter, je Platz Fenster und Maul; `seat(state, hard)` der EINE Schreiber
  (auch des Herausfahrens unter dem Zeiger, Endzustand zuerst), `settle_hard`, `slot_point(row, col)` und
  `slot_pose(row, col, out)` für den Riegel-Körper. Das Loch `TableScreen.PIT_STORE` fällt.
- Der gelagerte Riegel ist derselbe `StampStick` wie überall (Zustand `STORED`): er steckt geneigt im
  Schlitz, sein versteckter Teil wird an der Pult-Ebene abgeschnitten (Clip-Ebene im Material, wie beim
  Schubfach der Theke).
- `GameRun`: Obergrenze des Lagers (siehe 6), `packs_full()` wird wieder wahr.
- scene_root: `_sync_bench_stamps`, `_bench_stamps_home_hard`, `_sync_store_stamps`, `_store_stamps_hard`,
  `_land_pack_in_store`, `_fly_stamp_home`, `_bench_right_click` auf Riegel und Leser umstellen —
  weiter EIN Abgleich, EIN harter Weg, Endzustand zuerst.
- Brücke: Öffnung, Theke und Wetten zeigen bis Welle 3 noch Glas-Stempel; an der Ankunft im Lager
  wird der Körper getauscht.
- Probe `tools/godot_stick_welle3_probe.gd` → `E:/Generated Images/Fumble/riegel_spiel_<datum>/`; gemessen
  werden Bank, Band, Fenster-Schrift und Mini-Raster in Bildschirm-px an Weitsicht und Übersicht.

### Welle 3 · Riegel überall, Aufräumen
- `CardPackView` (Sichtfenster bleibt, zeigt die Mini-Form), `PackChoiceView` und die Öffnung im Hub (drei
  Betten statt Tabletts), `SecretShopBody` (Schubfach und Sonder-Platz: ein Bett), `bet_card_stack`,
  `bet_reward_body`, Auszahlungs-Ablage.
- `StampBody`, `PinGridBody` und ihre Tests löschen; `StampShapeView` nur behalten, wenn noch jemand sie nutzt.
- CLAUDE.md-Dateien nachziehen (Wurzel, `scripts/table/`, `scripts/ui/`, `scripts/core/`), `--import` einmal.

## 5. Entschieden (Spieler, 2026-12-14)

a) **ENTLADEN:** EIN violetter Entlade-Schlitz im freien Band rechts der drei Leser; er zählt zu den drei
   Riegeln der Prägung.
b) **Sonder-Wirkungen** (Pfeil, Veredelung, Operatoren, ×n) gibt es nur als Ein-Zellen-Riegel.
c) **Wörter:** im UI weiter „Stempel“ und „Lager“, der Körper heißt „Riegel“, der Platz „Leser“.
d) **Nummernschild der Würfel** wandert an den Kopf der Spalte.

e) **Lager:** 40 GEMEINSAME Plätze, keine festen Sorten-Reihen.

f) **Volles Lager** (40 Riegel): kein Stempel-Paket, kein Seelen-Paket und kein einzelner Stempel ist
   kaufbar, und eine Nebenwette, die einen Stempel zahlt, kann nicht gesetzt werden. Eine gesetzte
   Stempel-Wette und eine offene Paket-Wahl RESERVIEREN je einen Platz. Wegwerfen gibt es nicht.
g) **Ordnung im Lager:** nur automatisch (Sorte, dann Liste).
h) **Wert und Form:** EIN Budget je Größen-Klasse, verteilt auf die Zellen — große Formen sind breit, aber flach.
i) **Schlagkraft:** drei Stempel je Prägung sind schwächer als bisher; das bleibt so, KEINE Eichung.
j) **Seele und Erdungsklemme** belegen je einen der drei Leser.
k) **Entladen:** Regel unverändert (alle Ladungen, Ladungen² zufällige Stempelungen im Block, 1 Energie),
   aber nur EIN Riegel im Entlade-Schlitz.
l) **Drehung:** das Leser-Fenster zeigt die Form so gedreht, wie sie auf dem Brett liegt; der gelagerte
   Riegel zeigt sie ungedreht.
m) **Freie Fläche** neben der Bank bleibt in diesem Umbau leer.
n) **Andere Orte** (Schubfach, Öffnung, Wett-Gewinn): der Riegel liegt flach mit ganzem Deckel.

## 6. Offen

- Nichts vor Welle 1. Maße des Layouts (2.3) werden in Welle 2 gemessen.

## 7. Stand

### Welle 1 (2026-12-14) — gebaut
- **EIN Wert:** `BossStamp.roll_card(category, tier, rng)` würfelt Form × EINE Zelle, alle Zellen sind
  Kopien davon. `CARD_RECIPES` je Größe `{class, budget}`: klein 2–4, mittel 8–12, groß 12–18 Augen für die
  ganze Form; `BossStamp.card_value(budget, count)` = Budget / Zellen (ganzzahlig), mindestens 1. Beispiele:
  Punkt +2…+4, Paar +1…+2, Linie 3 +1; T-Stück/Quadrat +2…+3, Kreuz +1…+2, Ring +1; Linie 4 +3…+4,
  Haken/Gabel/Blitz +2…+3, Barren/Treppe +1…+2, Rahmen +1. Material- und Runen-Karten: ein Material bzw.
  eine Rune nach Seltenheit für alle Zellen (das „monolith“-Los ist gestorben). Neu `uniform()`,
  `is_special_kind(kind)`, `value_word()`. Feste Karten waren schon konform (Veredelung, Pfeil, Verdoppler,
  Operatoren einzellig; `filled(cell, n)` für Material/Rune) und blieben unverändert.
- **Texte:** `Pack.stamp_line` → „Linie · 3 Zellen · +2 Augen je Zelle · 2 Ladungen“, „Paar · 2 Zellen ·
  Rubin · 2 Ladungen“, „Punkt · ×2 · 1 Ladung“ (gemischte Alt-Stempel fallen auf die alte Zeile zurück).
  Die Lager-Lippe (`StampStoreView.lip_text`) nennt den Wert je Zelle statt der Summe, das Schwarzmarkt-Fach
  liest `stamp_line`. `StampNet.NUMBER_VALUES` ist gestorben.
- **Drei je Prägung:** `GameRun.PRESS_READERS` 3 (alle Einträge, Fehler `"readers"`), `PRESS_DOCK_SLOTS` 1
  (zählt nur entladende Stempel, die Erdungsklemme im Dock nicht), `PRESS_SLICES` = `PRESS_READERS`. Die alte
  Bank: `PressBenchView.pick_up` verweigert den vierten (`deny("readers")`, Text in `ERROR_TEXTS`),
  `dock_stamp_count()` neu, `"too_many"` heißt jetzt „Nur ein Stempel entlädt“.
- **Lager 40:** `GameRun.STORE_CAPACITY` 40, `store_reserved()`, `store_free()`, `store_full()`,
  `packs_full()` (wieder da, = `store_full`), statisch `takes_store_place(ware)`,
  `secret_offer_store_blocked(offer)`, `side_bet_store_blocked(bet)`; `SideBet.needs_store_place()`.
  Gesperrt: `purchase_pack` (→ −1), `purchase_card_pack` (→ null, auch Seelen-Pakete), `buy_secret_offer`,
  `can_place_side_bet`/`place_side_bet`. Anzeige ohne neue Fenster: Theke `place_sign`/`pack_info` Preis
  „Lager voll“ samt gesperrtem Knopf (`ShopController.STORE_FULL_TEXT`), Schwarzmarkt Zustand `STATE_BLOCKED`
  mit Nase „LAGER VOLL“, Wett-Preisfenster „Lager voll“ (`SideBetPanel.STORE_FULL_TEXT`).
- Tests: `test/unit/test_store_capacity.gd` (neu), `test_boss_stamp.gd`, `test_press_cards.gd`,
  `test_card_stamping.gd`, `test/integration/test_press_bench_view.gd`, `test_stamp_store_view.gd`,
  `test_shop_controller.gd`.

### Abweichungen und Offenes für Welle 2
- Ein Paket-Einsatz einer Wette rechnet seine frei werdenden Plätze mit (sonst wäre eine Karten-Wette mit
  Karten-Einsatz am vollen Lager nie setzbar).
- Freie Quellen (Frankiermaschine, Füllhorn, Schmuckkästchen, Boss-Prämie, Rückversicherung) legen auch über
  40 ein — Wegwerfen gibt es nicht. Das Lager der Welle 2 braucht dafür eine Antwort (Platz 41+?).
- `BossStamp.roll`/`roll_valued` und `Pack.deal_card` würfeln noch gemischte Deal-Stempel; im Spiel ruft sie
  niemand mehr (nur Tests) — Welle 3 kann sie löschen.
- Die Bank sperrt erst beim Aufnehmen des vierten; ein Hinweis „3/3“ an der Bank fehlt (Welle 2: Leser).

### Welle 2 (2026-12-14) — gebaut
- **Riegel:** `StampStick` (table/) mit `LENGTH` 4,4, `WIDTH` 1,7, `THICK` 0,22, `STUB` 0,95; Lampen je Ladung,
  Wert und Mini-Form (`tint_of`, `cells_of`, `word_of`), Clip-Ebene im Shader `stick_skin.gdshader`.
- **Prägebank:** Sockel `PressBenchBody.SOCKEL` 1,0 (Brett-Knoten `Brett`), Band mit drei Lesern und Entlade-Schlitz
  (`reader_mouth`/`reader_pose`/`reader_approach`, `seat({bays, readers, marks})`). `PressBenchView` meldet
  `band_rect`, `sockel_rect`, `window_rect(k)`, `stub_rect(k)`, `reader_state(k)`, `readers()`, `active_uid`,
  `activate`, `eject`, `discharge_uid`, `readers_full`, `store_waiting`; Dock, Brett-Stifte und Tray-Wand sind fort.
  `TableScreen.set_raised_floor(rect, lift, key)` kennt mehrere erhöhte Böden (`&"shop"`, `&"bench"`, `&"store"`).
- **Lager:** Speicherbank 4 × 10 (`StampStoreView`, `StampStoreBody`), kein Loch, Warteschlange `store_waiting`
  samt Hinweis „n warten aufs Lager“ im Info-Schirm.
- **scene_root:** ein Abgleich je Bild für Bank (`_sync_bench_stamps`) und Lager (`_sync_store_stamps`), je ein
  harter Weg; die Brücke: ein Glasstempel, der im Lager ankommt, wird frei und als Riegel mit `materialize` gebaut.
- **Layout:** die Bank wuchs um Sockel und Band; damit das Lager nicht unter den Hub reicht, steht der
  Info-Schirm NEBEN der Bank (oben bündig) und das Lager neben der Matrix im Streifen (`PressBenchView.layout(…,
  right_edge)`, `WorkshopView.drum_layout`). Maße und Proben siehe Wurzel-CLAUDE.md.

### Abweichungen und Offenes für Welle 3
- Info-Schirm und Lager stehen anders als in 2.3 geplant (siehe oben).
- Das Nummernschild steht weiter unter der Spalte; der Umzug an den Spaltenkopf fehlt.
- Seele im Leser: der Klick wählt die Spalte über die alte Seelen-Logik (`_target_at` „soul“); im Spiel nicht
  eigens durchgespielt.
- Das Ausfahren des überfahrenen Riegels im Lager ist getestet, in der Probe aber nicht sichtbar geworden
  (Zeiger-Warp off-screen).
- Leser-Minizelle in der Übersicht nur 3,4 Bildschirm-px.
- Welle 3: Riegel in Paketen, Öffnung, Theke, Wetten; `StampBody`/`PinGridBody` löschen; Probe
  `tools/godot_stamp_store_probe.gd`/`godot_stamp_holders_probe.gd` nachziehen. Die alte Probe
  `tools/godot_stamp_bench_probe.gd` ist gelöscht (ersetzt durch `godot_stick_welle3_probe.gd`).

### Welle 3 (2026-12-14) — gebaut
- **Riegel überall, flach mit ganzem Deckel:** `StampStick.bedded(pack, host, across)` (Bett: Lackplatte, Stahlrand,
  Lichtfuge in der Sortenfarbe; `bed_size`, `stick_of`, `lay_in_bed`). Quer (`across`, freies Ende Bild-rechts) dreht
  Wert und Raster, damit sie aufrecht lesen. Schubfach der Theke längs, Sonder-Platz des Regals quer, Öffnung im
  Hub quer, Wett-Gewinn (`BetCardStack`) und Lesegerät der Auszahlung (`BetRewardBody`) quer, geworfener Einsatz quer.
  Die Paket-Hülle behält ihr Sichtfenster mit der Mini-Form.
- **Öffnung:** je Bucht der gemalte DRUCK der Form (Raster 4 × 4 in Würfelkante, Zellen in der Sortenfarbe) und
  darunter das BETT mit dem Riegel (`PackChoiceView.tray_layout(…, bed)`, `bed_rect`, `bed_px`). Die Riegel erscheinen
  versetzt; gewählt fliegt derselbe Riegel in seinen Lager-Schlitz.
- **Brücke fort:** `_fly_stamp_home(stick, uid)` und `_land_flying_stamp` kennen nur noch Riegel.
- **Gelöscht:** `StampBody`, `PinGridBody` samt Tests, die Proben `godot_stamp_store_probe.gd` und
  `godot_stamp_holders_probe.gd`, `BossStamp.roll`/`roll_valued`/`STAMP_RECIPES` samt Helfern, `Pack.deal_card`/
  `deal_sort_of`, `TableScreen.PIT_STORE` (Platz 0 ist frei, `MAX_PITS` bleibt 56), `SecretShopBody.DRAWER_GRID`/
  `SPECIAL_GRID`, `PACK_FAB_PER_CELL`/`PACK_FAB_MAX`/`PACK_TRAY_RIM*`, `_build_choice_tray`, `_fab_time`.
- **Lesbarkeit (3d):** das Mini-Raster ist auf den Umriß der Form zugeschnitten (`StampStick.fit_pitch`). Deckel:
  Schirm 1,5 × 1,3 (vorher 1,3 × 1,3), Teilung höchstens 0,5 (vorher fest 0,3). Fenster an Leser und Lager:
  Feld 0,86 × 0,84, Teilung höchstens 0,42 (vorher fest 0,2). Der überfahrene Lager-Riegel fährt auf 3,0 aus
  (vorher 2,7), damit der größere Schirm ganz zu sehen ist. Gemessen (1280 × 720), Bildschirm-px je Mini-Zelle:

  | Form | Leser weit vorher → nachher | Übersicht vorher → nachher | Deckel weit vorher → nachher |
  |---|---|---|---|
  | Punkt, Paar, Winkel, Quadrat | 5,0 → 10,4 | 3,4 → 7,1 | 7,5 → 12,4 |
  | Linie 3, T-Stück | 5,0 → 7,1 | 3,4 → 4,8 | 7,5 → 10,8 |
  | Kreuz | 5,0 → 7,0 | 3,4 → 4,7 | 7,5 → 10,8 |
  | Linie 4 | 5,0 → 5,3 | 3,4 → 3,6 | 7,5 → 8,1 |

  Das Band wurde nicht tiefer.
- **Nummernschild** steht am Kopf der Spalte (war in Welle 2 schon im Layout, jetzt im Test gehalten).
- **Seele und Erdungsklemme im Leser:** `test/integration/test_reader_soul_and_clamp.gd` (stecken → Spalte → Geist →
  Prägen bucht, Seele brennt aus; Klemme ohne Lage, Prägung frei; beide zählen gegen 3).
- **Belegung „n/3“** links auf dem Band (`PressBenchBody.tally_text`, voll bernstein).
- Probe `tools/godot_stick_welle3_probe.gd` → `E:/Generated Images/Fumble/riegel_spiel_2026-12-14/welle3/`
  (Werkstatt weit, Band nah, Lager mit ausgefahrenem Riegel, Seele mit Fassungs-Geist, Theke, Übersicht, Öffnung).

### Offen nach Welle 3
- Linie 4 bleibt im Fenster klein (eine Linie über vier Zellen füllt die Fensterbreite schon); größer ginge nur mit
  einem breiteren Fenster oder ohne Wert daneben.
- Der Fassungs-Geist einer Seele ist schwach (ein Ring um die Fassung); ein kräftigerer Geist wäre Sache der Bank.
- Der Wert-`Label3D` des Riegels wird von der Clip-Ebene nicht abgeschnitten (Leser und Lager verdecken ihn heute).
- Die Paket-Hülle zeigt im Sichtfenster weiter das feste 4 × 4-Druckraster, nicht den Zuschnitt.

