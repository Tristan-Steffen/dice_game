# Plan: Der VORRAT SITZT — die FASSUNG (2026-12-03)

Baut auf `docs/archive/plan_vorrat_ladestreifen.md` und dem Stand im Arbeitsbaum auf (`PoolFeederSled`,
`PoolFeederFrame`, `scene_root._sync_pool_feeder`, `test/integration/test_pool_feeder.gd`,
`tools/godot_pool_feeder_probe.gd`). Spieler-Wahl „D2 · Fassung mit Lichtgrund“ aus drei
Entwürfen mit SITZENDEN Würfeln (`tools/blender_pool_variants.py`, `build_d2`; Bilder
`E:/Generated Images/Fumble/wuerfel_vorrat_entwuerfe_2026-12-03/runde5_fassung/d2_flach.png`,
`d2_flachrunde.png`, `d2_oben.png` — VOR dem Bauen ansehen, sie sind die Vorlage).

**Der Anlaß (gemessen im Spiel):** über 30 schwebenden Würfeln ist vom Ladestreifen im Laden
fast nichts zu sehen (`E:/Generated Images/Fumble/vorrat_ladestreifen_spiel_2026-12-03/
2_pool_station.png`). Sitzen die Würfel, bleiben Fassung und Sitz-Kachel in den Lücken lesbar.

## Spieler-Entscheide (verbindlich)

1. **Nur der VORRAT sitzt.** Warteschlange, Podest, Schale und jede andere Schwebe-Station
   bleiben Zahl für Zahl unverändert. Die GRÖSSE des Würfels ändert sich nirgends
   (`DiceTrayView.DIE_SCALE`).
2. **Runden-Park:** der Träger sinkt so tief, daß die sitzenden Würfel mit ihrer OBERSEITE knapp
   über der Tischfläche stehen (EINE benannte Konstante für den Überstand, Startwert 0,25 Welt),
   statt wie bisher halb herauszuragen.
3. **Der Ladestreifen bleibt:** Lamellen, Schienen, Brücke, Zähler, Zeiger, Sitz-Kacheln,
   Zustands-Sprache und der Abgleich. Die NÄPFE des Schlittens und die Stasis-Emitter des Vorrats
   sterben, die FASSUNG tritt an ihre Stelle.

Keine Regel, keine Buchung, kein Layout anderer Möbel ändert sich.

## 1. Der sitzende Vorrat (`DiceTrayView`, dice/)

- Eine Sitz-Art je Tray (Export, Default = schwebend wie heute; `scenes/dice_pool_tray.tscn`
  schaltet den Vorrat um). Sitzend: die Würfelmitte ruht auf Sitzhöhe + halber Würfelkante,
  KEIN Wippen, KEIN Gieren (die Ziffer steht fest in `YAW_REST`), KEIN `StasisEmitter` (nicht
  gebaut bzw. fort — `slot_emitter(i)` muß für den Vorrat trotzdem gefahrlos fragbar bleiben,
  jede Stelle prüfen, die ihn anfaßt).
- **EINE Quelle für die Ruhehöhe.** Heute liest der Code an vielen Stellen
  `DiceTrayView.FLOAT_HEIGHT` für den VORRAT (u. a. `POOL_PARK_DEPTH`, `_tray_shaft_depth`,
  `slot_home_position(seat, true)`, die Träger-Abfahrt `_leave_carrier_seats`, der Start- und
  Landepunkt der Fahrt Pool ⇄ Podest, die Paket-Zuordnung, der Tausch, die Hebebühnen der
  ersetzten Sitze). Jede dieser Stellen fragt künftig das TRAY (eine Instanz-Methode für die
  Ruhehöhe der Würfelmitte); `FLOAT_HEIGHT` bleibt die Schwebehöhe der schwebenden Trays. Mit
  Grep ALLE Treffer von `FLOAT_HEIGHT` und `slot_home_position` durchgehen und je Treffer
  entscheiden: Vorrat (→ Tray fragen) oder Warteschlange/anderes (bleibt).
- Der in der letzten Welle eingeführte `emitter_lift` ist damit tot: entfernen (Skript, Szene,
  Test), wenn ihn nichts mehr braucht.
- **Gehobene Zustände heben vom SITZ ab:** der angeheftete Würfel (`set_slot_lift`,
  `POOL_PIN_LIFT`), die Labor-Wahl (`_sync_labor_marks`) und der Ersatz-Entwurf einer
  Paket-Option über ihrem Sitz (`_sync_assign_bodies`) messen an der Ruhehöhe des Trays. Die
  Hubmaße so wählen, daß der gehobene Würfel klar über seinen Nachbarn liest (Vorlage: Sitz 23
  in `d2_flach.png`, etwa eine halbe Würfelkante) und der Entwurf frei über dem alten Würfel
  schwebt (Vorlage: Sitz 4).

## 2. Die FASSUNG (`PoolFeederSled`, table/)

Je Sitz statt Napf und Ring (Maße aus `build_d2`, in Welt, an die echte Würfelkante anpassen):

- das BETT: flache Platte knapp größer als der Würfelfuß, auf der Lamelle; sie trägt den
  LICHTGRUND — schwach in der Zustandsfarbe, sobald der Sitz einen Zustand hat, dunkel bei LEER;
- der KRAGEN: niedriger Stahlrahmen um das Bett (Vorlage 0,14 hoch, außen ~2,1);
- die LICHTKANTE: schmaler Leuchtrahmen oben auf dem Kragen in der Zustandsfarbe;
- die SITZ-KACHEL bleibt in der Lücke links vom Sitz und darf wachsen, soweit die Lücke zwischen
  zwei Kragen es zuläßt (Ziel: Nummern deutlich größer als die heutigen ~12 Bildschirm-px an der
  Pool-Station). Die erste Spalte bleibt im Saum des Lochs.

Der Würfel sitzt im Kragen auf dem Bett. `seat(states, hard)` bleibt der EINE Schreiber,
Materialien je Zustand geteilt; stumm unter dem Raster wie bisher (`set_muted`). Die leeren
Lamellen hinter der letzten Zeile tragen dunkle Fassungen und blanke Kacheln.

Die Sitz-Lampen der Schienen und die Spalten-Lampen der Brücke (`PoolFeederFrame`, je Sitz ein
Segment, seit dem letzten Stand) bleiben unverändert.

## 3. Park, Schacht und Fahrten (`scene_root`)

- `POOL_PARK_DEPTH`: aus der Ruhehöhe des Vorrats gerechnet, so daß die Würfel-Oberseite um den
  benannten Überstand über der Fläche steht. Prüfen, was an „der Vorrat ragt heraus“ hängt
  (kein Schirm über dem Pit, Spiegelung aus, `_carrier_park`, die liegende Ablage) und es auf
  den neuen Stand ziehen.
- Die Glas-Ansicht (`_tray_shaft_depth`, Raster): Tiefe aus der Ruhehöhe; unter dem Schirm darf
  nichts herausragen. Die Fassung des Rasters und seine Kamera bleiben.
- Die Träger-Abfahrt eines gezogenen Würfels, das Vorrücken und das Rundenende laufen wie
  bisher, nur von der neuen Höhe.
- Pool ⇄ Podest, Tausch, Paket-Einsetzen, Labor-Flüge: Start und Landung am SITZ. Ein landender
  Würfel setzt sich (kurzes Setzen wie beim Trage-Bogen der Karten ist erlaubt, kein neuer Effekt
  nötig).
- Die Klick-Körper der Sitze (`SLOT_PICK_LAYER`) und der Zeiger-Strahl treffen den sitzenden
  Würfel; prüfen, daß Hover, Tipp, Doppelklick aufs Pool-Feld und Zug weiter greifen.
- Würfel-Effekte am Sitz (Seelen-Funken, Lichtlache unter dem Würfel): ansehen, ob sie sitzend
  noch stimmen; eine Lichtlache, die IM Bett liegt, darf bleiben, eine, die durch die Lamelle
  schneidet, wird für den Vorrat ausgeschaltet.

Endzustand zuerst, EIN Schreiber je Ort, jeder Abbruch durch den bestehenden harten Weg
(`_reset_tray_stage_hard`, `_seat_carrier_hard`, `_migrate_bench_to_pool`) — keine neuen Wege.

## 4. Tests, Probe, Doku

- `test_pool_feeder.gd` anpassen (Fassung statt Napf, Lichtgrund je Zustand, Kachel-Maße, keine
  geteilten Flächen). Tests, die die Schwebe des VORRATS festhalten, auf die Sitz-Art umstellen;
  die Warteschlange behält ihre Tests, und EIN Test hält fest, daß sie weiter schwebt und der
  Vorrat sitzt, nicht wippt und keinen Emitter zeigt.
- Sichtprobe (`tools/godot_pool_feeder_probe.gd` erweitern) →
  `E:/Generated Images/Fumble/vorrat_fassung_spiel_2026-12-03/`: Laden weit, Pool-Station, ein
  gewählter Würfel auf dem Podest (leerer Sitz gold), ein angehefteter Würfel, Runde gezurrt und
  vorgerückt, Raster offen, eine Nahaufnahme der Fassung. Die Bilder ANSEHEN, gegen die Vorlage
  halten und nachziehen (verdeckte Kacheln, Flimmern, Würfel im Kragen versunken oder schwebend,
  Würfel durch den Schirm des Rasters).
- Doku: der Punkt zum LADESTREIFEN in der Wurzel-`CLAUDE.md` und der Absatz in
  `scripts/table/CLAUDE.md` werden auf den sitzenden Vorrat gezogen (samt gemessenen Maßen und
  der Lampen-Regel der Schienen: je Sitz ein Segment, linke Hälfte der Reihe links, rechte
  rechts, von oben nach unten = von links nach rechts). Wo andere Punkte der Wurzel-Datei vom
  SCHWEBENDEN Vorrat sprechen, genügt EIN Satz im Ladestreifen-Punkt, der das als Geschichte
  benennt — die alten Punkte nicht umschreiben.

## 5. Lauf-Regeln (verbindlich)

- Godot: `E:/Godot/Godot_v4.7-stable_win64_console.exe`. JEDER Lauf im VORDERGRUND mit
  Bash-`timeout` — auch die volle Suite. NIE `run_in_background`, kein `sleep`-Polling, kein
  Warten auf Hintergrundarbeit. Jede Probe und jeder Boot mit `--quit-after N`, Proben off-screen
  (`--position 4000,2400`, `--resolution 1280x720`).
- Während der Arbeit nur EINZELNE Testskripte per `-gselect`; die VOLLE Suite genau EINMAL am
  Ende (Timeout 600 s), danach das Log auf `Ignoring|Parse Error` prüfen.
- `--import` nur, falls eine `class_name` neu entsteht oder umbenannt wird.
- `scene_root.gd` wird von keinem Test geparst: nach Änderungen einmal booten
  (`--headless --quit-after 200`) und das Log lesen.
- Im Arbeitsbaum arbeitet eine ANDERE Sitzung an `scripts/core/*`, `scripts/data/*` und
  Teilen von `scene_root.gd` (Energie-Überlauf, Material-/Runen-Wirkungen). Diese Dateien bzw.
  Stellen nicht anfassen, nichts zurücksetzen, nichts stashen, kein `git checkout`/`reset`,
  KEIN Commit, kein Push. Fehlschläge der vollen Suite je Test zuordnen: eigene Dateien oder
  fremde Baustelle — und das im Bericht getrennt ausweisen.
- Nach jeder Phase die eigenen Dateien auf zerdrückte Escapes prüfen.
