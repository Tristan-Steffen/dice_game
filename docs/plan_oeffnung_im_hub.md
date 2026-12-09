# Plan: Die ÖFFNUNG zieht in den HUB

Spieler-Entscheid 2026-12-08. Die Werkstatt behält EINE Aufgabe (Würfel prägen) und
verwandelt sich nie mehr; Karten- und Würfel-Pakete öffnen im HUB. Der Tisch liest
danach von links nach rechts: die THEKE verkauft, der HUB öffnet, die WERKSTATT wendet an.

## 1 · Was der Spieler erlebt

- Ein gekauftes Paket fliegt aus der Theke im Trage-Bogen in den Hub (kurzer Weg nach
  rechts). Der Hub schlägt die Seite ÖFFNUNG auf (Blende `HubView.PAGE_FADE`, keine
  Hebebühne mehr: 0,3 s statt 1,28 s).
- Die Seite nutzt das hohe Format des Hubs: schmaler Kopf (Paketname, „Wähle K von N“,
  Energie bei Karten, rechts der WURFPLATZ des Glückswürfels), in der Mitte die Buchten
  (die Rechnung `bay_layout` wählt die Spalten selbst, im Hub eher zwei je Reihe), am
  Fuß das Auskunft-Display und die Tasten.
- Der Glückswürfel würfelt IN der Seite, neben dem Zähler, der sein Ergebnis nennt.
  Der Wurfplatz rechts neben der alten Zone ist gestorben.
- WÜRFEL-Paket: Hub und Pool sind Nachbarn. Die Kamera rahmt Hub ∪ Pool-Feld; gezogen
  wird eine Option ein kurzes Stück nach rechts auf einen Pool-Würfel. Alles am
  Zuordnen (Entwurf, „Einsetzen (k)“, Hebebühnen der ersetzten Sitze) bleibt.
- KARTEN-Paket: die Kamera rahmt NUR den Hub (Hub ∪ Magazin wäre ~54 % breiter als
  heute, die Karten würden kleiner). Das Blättern im Magazin während der Öffnung ist
  gestorben; dafür nennt die Auskunft einer Option, wie viele Karten dieser Sorte das
  Magazin schon hält. Bestätigte Karten fliegen wie bisher im Trage-Bogen ins Magazin.
- BLOCK-ANSICHT: sie teilt sich die Auslage und zieht darum mit in den Hub (die Würfel
  fliegen von ihrer Reihe nach links in die Buchten). Regeln unverändert.
- Die Werkstatt bleibt während einer Öffnung STEHEN: Vorschau, Info-Schirm, PRÄGEN,
  Podest samt gewähltem Würfel, UPGRADES. Bedient wird sie derweil nicht (modal wie
  bisher), aber ihr Inspektor antwortet dem Zeiger über einem Vorrats-Würfel.
- Modul-Pakete öffnen weiter in der Wurfgrube.

## 2 · Die Seite ist ein SCHIRM mit versenkten Würfel-Sitzen

Der Hub ist ein Schirm. Buchten, Schilder, Display-Grund und Tasten sind GEMALT
(`PackChoiceView`); Karten liegen flach auf dem Glas; nur die Würfel-Sitze sind echte
Mulden (Löcher `PIT_AUSLAGE_SEAT0…`, darunter Bett, Wand, Messingrand, Eck-LEDs aus
`AuslageBody`), damit kein Würfel eine Netz-Zelle deckt. Lackrahmen, Grundplatte,
Halter, Schild-Fenster, Display-Körper und Tasten-Kappen der Auslage sterben.

## 3 · Vorrang im Hub

Die ÖFFNUNG schlägt jede andere Hub-Seite außer Titel und Lexikon: Startseite,
Auszahlungs-Seite (sie ist dann schon kassiert) und die Seite BOSS-WÜRFEL der
Deal-Wahl. Eine gewählte Deal-Karte und ihre angeheftete Lage bleiben stehen und
kehren zurück, wenn die Öffnung endet (`_sync_deal_desk` weicht, solange
`_opening_in_use()`). Verdrängt Titel oder Lexikon die Seite, geht alles den EINEN
harten Weg (`_settle_pack_openings`, `_close_block_view_hard`); die Auswahl bleibt in
GameRun und öffnet neu.

## 4 · Wellen

### Welle 1 — die Auslage steht im Hub
1. `HubView`: Seite ÖFFNUNG (PackChoiceView als angehängte Seite oder eigenes
   Fenster im Hub-Rechteck — der Agent wählt, was die Eine-Seite-Regel sauber trägt),
   Meldung des Seiten-Rechtecks in Display-Pixeln, Einrückung um den Deckelrahmen.
2. `PackChoiceView`: Rechteck-Quelle ist der Hub; `_frame_rects` für das hohe Format
   (Kopf, Buchten, Fuß mit Display und Tasten; Block: Zusammenfassung und Würfel-Karte
   im Fuß); Wurfplatz im Kopf (`luck_px()`); gemalte Buchten, Schilder, Tasten;
   Auskunft „Im Magazin: n“ bei Karten. `info_px`/`keys_px`/`lift_px` entfallen.
3. `AuslageBody`: nur noch die Würfel-Sitze.
4. `scene_root`: `_opening_area_rect`, `_place_choice_window`, `_luck_die_roll_px`,
   `_frame_opening`/`_dice_opening_frame_px`/`_card_opening_frame_px`,
   `_frame_block_view`, Klick-Weiterleitung; die Zone fährt nie mehr
   (`_sync_pack_areas` verwandelt nichts, `opening_shown` bleibt falsch, das Podest
   behält seinen Würfel, Kammer und Info-Schirm bleiben); `_card_opening_browse` tot.
5. Tests (`test_pack_choice_view`, `test_auslage_body`, neu: Vorrang der Seite),
   Sichtprobe `tools/godot_hub_opening_probe.gd` →
   `E:/Generated Images/Fumble/oeffnung_im_hub_2026-12-08/`.

### Welle 2 — Aufräumen (erledigt 2026-12-08)
`zone_shaft`, `info_shaft`, `_ride_zone`, `_ride_lift_*`, `_zone_riders`,
`_seat_zone_hard`, `_widen_lift`, `_zone_cavity_reach`, `PIT_OPENING`,
`PIT_INFO_SHAFT`, `WorkshopView.opening_shown`/`EQUATION_NODES`/`browse_only`,
`DieViewDress.zone_bodies`/`set_zone_shown`, `drum_layout`-Einträge `zone_bottom`,
`lift`, `auslage_info`, `auslage_keys` (der Info-Schirm wächst auf volle Höhe zurück),
`PackChoiceView.zone_rect`/`area_beside`/`panel_width_for`; CLAUDE.md-Abschnitte zu
Öffnungs-Zone, Auslage und Inspektor neu schreiben.

Bewusst geblieben: `MAX_PITS` 56 (die Plätze 36 und 55 sind frei, `clear_lift_pits`
räumt sie mit, harmlos); `TableScreen.opening_window` samt `place_`/`show_opening_window`
(die Hub-Seite hängt daran); `holed_skin` (für `PIT_SOCKET`); `_pool_cavity_reach`
(begrenzt vom Walzen-Graben, nicht von der Zone); die Knoten `Teile`/`Podestteile`/
`Vorschauteile`/`Schalter` in `DieViewDress` (nur noch Ordnung).

## 5 · Maße (gemessen 2026-12-08, 1280 × 720)

Hub ≈ 1069 × 1200 Display-px (28,5 × ~32 Welt), x ≈ 1806–2874, Unterkante 3127,3;
Pool x 2916,4–3501,4, y 1994,8–2482,3. Heute: Zone 1329,1 × 570,9 plus Display
517,8 × 255,7. Würfel und Karten schrumpfen nie (EINE Größe je Ding); zu messen sind
Netz-Zelle je Paketgröße in Display- und Bildschirm-px gegen die alten Werte
(Würfel 2: 122,1; Würfel 6: 67,2; Karten 3: 93,5; Karten 5: 43,7; Block 67,2).

Gemessen: Seite x 1823,2–2850,7, y 1893,5–3106,7 (1027,5 × 1213,1); Wurfplatz 103,7;
Display 717,2 × 308,3 (Karten 205,5 hoch, Block 497,3 breit). Netz-Zelle neu (alt):
Würfel 2 112,1 = 73,0 Bildschirm-px (122,1); Würfel 6 73,1 = 45,3 Bildschirm-px (67,2); Karten 3 82,8 =
49,9 (93,5; 1 Spalte × 3 Reihen, Karte links, Netz rechts); Karten 5 73,1 = 45,9
(43,7); Block 73,1 (67,2). Bucht bei 6 Würfeln 332,9 × 351,2, Sitz 86,4. INFO-SCHIRM
nach Welle 2: x 3600,6–4214,2, y 2280,7–2546,0 (613,6 × 265,3; davor 595,8 breit),
an der Werkstatt-Station 404,2 × 174,8 Bildschirm-px.
