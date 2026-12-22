# Plan: Ordnung und Blickführung der WERKSTATT

Stand 2026-12-22. Gebaut sind Abschnitt 1 und alle drei Wellen. Anlaß: die Werkstatt zeigt alles gleich laut.
Aufnahmen: `E:/Generated Images/Fumble/werkstatt_zustaende_2026-12-22/`
(Probe `tools/godot_workshop_states_probe.gd`: Lager leer, 15 Stempel, Stempel in der Hand, Plan fertig).

## 1. Schon gebaut (Schnellkorrekturen)

- Der nächste Schritt nennt den Grund, wenn kein Stempel zu wählen ist (`idle_block`): Lager leer,
  Prägung verbraucht, Runde läuft.
- ANWENDEN ist matt, bis der Plan steht. FERTIG trägt den Goldsaum nur, wenn hier nichts mehr zu tun
  ist. Nie beide zugleich (`key_state`).

## 2. Befund (vor Welle 1)

Anteile am Bild bei 1280 × 720, Weitsicht:

| Teil | Anteil |
|---|---|
| Ziffern-Matrix | 17,6 % |
| Lager | 16,8 % |
| **Brett (hier wird gearbeitet)** | **8,4 %** |
| Info-Schirm | 3,0 % |

1. **Das Brett ist halb so groß wie die Matrix**, obwohl die nur auswertet. Eine Zelle ist rund 39 px hoch.
2. **Ein gehefteter Stempel verschwindet fast.** Der Geist in der Hand liest sich gut (Fläche, Saum, Hub).
   Geheftet bleiben gefärbte Ziffern und ein schwacher Saum, der neben den Seelen-Säumen untergeht.
3. **Der Vorrat ist das Lauteste im Bild**, dient hier aber nur der Blockwahl.
4. **Unterzeilen sind zu klein**: ANWENDEN, ENDZIFFER, FERTIG und die Seelen-Namen stehen bei rund
   6–7 px, unsere Grenze ist 10 px.
5. **Die Blockwahl gibt es doppelt**: Nummernschilder am Vorrat und Tasten 1–4.
6. **ENDZIFFER** ändert das Brett, steht aber wie eine Handlung unter ANWENDEN.

Was bleibt: Brett, Leser, Geist, Lager-Fenster (Form und Wert lesen sich auch bei 15 Stempeln).

## 3. Schranke

EINE Größe je Ding: das Brett wächst nicht als Körper. Größer wird es nur, wenn die Station flacher
wird oder die Kamera näher kommt. Gerechnet mit der Formel von `workshop_wide_origin`
(sie trifft den heutigen Stand: Brett 8,6 % gerechnet, 8,4 % gemessen):

| Grundriß | Brett | Matrix | Zelle | Preis |
|---|---|---|---|---|
| heute | 8,6 % | 18,4 % | 39 px | |
| **A: Matrix unters Brett, Lager 7 × 7 unter den Vorrat** | 9,3 % | 10,4 % | 41 px | Lager 50 → 49 |
| B: wie A, Matrix rechts vom Brett | 10,3 % | 6,0 % | 43 px | wie A; Spalten nicht bündig |
| C: wie B, Lager nur 7 × 5 | 12,4 % | 5,2 % | 48 px | Lager 50 → 35, Spielregel |
| Fokus-Kamera: Brett, Leser, rechte Spalte | 23,9 % | – | 68 px | Lager außer Bild |

Umstellen allein bringt also wenig Größe. Der große Hebel ist die Kamera; die Umstellung bringt Ordnung.

## 4. Empfehlung: A plus Fokus-Kamera

```
 VORRAT        BRETT 6 × 6       ANWENDEN
 (Block-       LESER             [ENTLADEN]
  schilder)    ----------        INFO-SCHIRM
 LAGER 7 × 7   MATRIX            FERTIG
 = Material    = Arbeit          = Handeln
```

- Links liegt, was man nimmt; in der Mitte, woran man arbeitet; rechts, was man auslöst.
- Die Matrix nimmt die Spalten-Teilung des Bretts: Würfel 3 steht genau unter Würfel 3. Ziffer und Summe
  liegen in den Fugen links und rechts. Eine Zeile mindestens 30 Display-px, sonst fällt die Schrift unter 10 px.

### Welle 1: Lesbarkeit und Fokus (GEBAUT)
- Gehefteter Stempel: derselbe geschlossene Umriß wie der Geist, ohne Puls und Hub. `PressBenchView.pin_areas`
  meldet, `PressBenchBody._write_pins` baut.
- Mit Stempel in der Hand treten Vorrat und nicht getroffene Platten zurück; die getroffenen bleiben voll,
  die Ziffern überall hell (`aiming`, `scene_root._sync_bench_focus`).
- ANWENDEN trägt kurze Gründe in lesbarer Größe, die kleinen Tasten nur ihr Wort, die Fassung nur das
  Kürzel der Seele, das Nummernschild nur die Ziffer; den Rest sagt der Info-Schirm.
- Abnahme: im Bild „Plan fertig“ findet man jeden Abdruck ohne Zeiger.

### Welle 2: Grundriß A (GEBAUT)
- Gemessen: Brett 8,4 % (unverändert), Matrix 11,5 %, Lager 15,5 %, Info-Schirm 4,5 %. Das gerechnete
  Wachstum auf 9,3 % blieb aus: Lager und Matrix enden bündig auf der Hub-Kante, die Station ist darum
  so tief wie vorher. Größer macht das Brett nur Welle 3.
- `StampStoreView.ROWS/COLS` 7 × 7, `STORE_CAPACITY` 49; `WorkshopView.drum_layout`, `BlockSummaryView`
  (Teilung vom Brett). Tests: `test_workshop_drum_layout`, `test_store_capacity`, `test_block_summary_view`,
  `test_stamp_store_view`, `test_digit_matrix_body`.
- Tasten 1–4 entfallen; das Schild am Vorrat wählt, eine Sperre nennt der Info-Schirm.
- ENDZIFFER ist ein schmaler Schalter rechts neben dem Kopf der Matrix.
- FERTIG rückt ans Ende der rechten Spalte, weg von ANWENDEN.

### Welle 3: Fokus-Kamera (GEBAUT)
- Der Doppelklick auf die Bank (`zoom_workshop_close`) rahmt Brett, Leser und Info-Spalte. Gemessen: Brett
  24,0 % (vorher 8,4 %), Info-Schirm 11,4 %. Kein automatisches Fahren bei jedem Stempel.
- Zurück führen ein zweiter Doppelklick (auch mit Stempel in der Hand, neben dem Brett) und der Rechtsklick
  mit leerer Hand; die Ruhe des Info-Schirms nennt den Weg. Wo er gilt, sagt `PressBenchView.takes_zoom`.
- FERTIG und das Lager liegen außerhalb des Bilds, nachgeladen wird aus der Weitsicht. Die Schilder des
  Vorrats bleiben am linken Rand sichtbar.

## 5. Entscheidungen des Spielers
1. Entschieden: Lager 49, Tasten 1–4 gestrichen.
2. Entschieden: Nahsicht nur per Doppelklick.

Nicht geprüft: Entlader an, volles Lager. B und C sind
nur gerechnet.
