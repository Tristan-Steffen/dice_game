# Plan: Pakete zeigen Sorte und Seltenheit

Stand 2026-12-21: GEBAUT, im Spiel verdrahtet, ungespielt. Vom Spieler entschieden: außen stehen NUR Sorte und Seltenheit. Aussehen gewählt: Entwurf C, Echte Waren. `[U]` = geschätzt, ungemessen (der Simulator läuft nur auf Ansage).

Bilder: `E:/Generated Images/Fumble/paket_magazin_2026-12-21/runde3/`, gerendert in Blender (`tools/blender_pack_goods.py -- <ziel.png> <A|B|C> [samples] [prozent]`); A und B zeigen vorn die fünf Sorten und hinten eine in vier Seltenheiten.

## 1. Warum
- **Zwei Leitern**: Stempel, Module und Topf-Gewinne kennen vier Seltenheiten, Stempel- und Seelen-Pakete noch Standard/Edel/Royal.
- **Die bessere Güte ist fast immer der bessere Kauf**: Augen × Zellen je normalem Zahlen-Stempel im Mittel etwa 11 / 26 / 50, Preis $9 / $12 / $17.
- **Die Wahl ist oft keine**: eine Seltenheit ist das Zweieinhalb- bis Fünffache der vorigen, also gewinnt die seltenste Option.
- **Der Phänotyp ist unsichtbar**: Normal, Breit und Hoch spielen sich verschieden, das Paket verschweigt sie.
- **Sonder-Paket**: legendäre Werkzeuge sind 40 % seiner Würfe, so viele wie epische, seltene nur 20 %.
- **Hüllen toter Datenträger**: Lochtasche, Kassettenfach, Blister; darin liegen Riegel. Beide Stempel-Bahnen heißen „KARTEN“ und können zwei gleiche Pakete zeigen.

## 2. Leitsatz
Außen steht nur, was von Paket zu Paket verschieden ist UND den Kauf entscheidet: Sorte und Seltenheit. Was immer gilt (3 zeigen, 1 wählen), sagt das Info-Display; Form, Wert, Material und Ladungen zeigt die Öffnung. Runde 1 (drei Fächer je Hülle) ist verworfen: die Fächer lasen als drei verschiedene Dinge. Runde 2 (Zeichen auf glatten Blöcken) ist verworfen: sie wirkte künstlich, nicht wie Ware, die ein echtes Casino anbietet.

## 3. Regeln
### 3.1 Seltenheit statt Güte
Standard/Edel/Royal sterben. Jedes Paket trägt eine Seltenheit (`Pack.RARITY_*`). Was sie verspricht, hängt an der Ware:
- **Gewürfelte Ware** (Zahlen, Material; Vorrat endlos): alle drei Optionen haben die Seltenheit des Pakets. Mit `STEP_UP_CHANCE` 10 % `[U]` liegt EINE eine Stufe höher (nicht bei Legendär).
- **Katalogware** (Sonder, Seelen, Module; feste Stücke): EINE Option hat die Seltenheit des Pakets, die zwei anderen höchstens diese, ohne Dublette. Drei gleiche gehen nicht auf: der Laden kennt 2 epische Module, es gibt 3 legendäre Seelen und 2 seltene Sonderstücke. Fehlt ein Stück (Unikat im Besitz), füllt die nächstniedrigere Seltenheit; reicht auch das nicht (seltenes Sonder-Paket), die nächsthöhere.

### 3.2 Die Pakete
| Paket | Optionen | Die Frage innen |
|---|---|---|
| Zahlen | immer je ein Normal, Breit, Hoch | Fläche oder Spitze? |
| Material | drei VERSCHIEDENE Materialien | welches Material, für welche Stufe? |
| Sonder | nach 3.1 | welcher Regelbrecher? |
| Seelen | nach 3.1 | welche Seele, für welchen Würfel? |
| Module | nach 3.1 | welches Modul, für welche Kombination? |

- Kein Paket verrät einen Inhalt: die sichtbare vorderste Karte (`front`) stirbt, **Neu mischen** würfelt alle drei Optionen neu.
- Verworfen: eigene Breit- und Hoch-Pakete (verdünnen vier Plätze), 2er- und 5er-Pakete (nicht mehr vergleichbar), Material-Pakete aus nur einem Material (müßten es außen nennen).

### 3.3 Bahnen
`SHOP_PACK_LANES` = Zahlen, Material/Sonder (3 : 1), Seelen, Module. Im Mittel liegen damit 1,0 Zahlen-, 0,75 Material- und 0,25 Sonder-Pakete aus (heute 1,06 / 0,71 / 0,24); zwei gleiche Pakete gibt es nicht mehr. Der einzelne Sonderposten (ab `SHOP_SPECIAL_TIER`) ersetzt nur Bahn 2. Die Schilder nennen die Sorte.

### 3.4 Zahlen
**Auslage der Zahlen- und Material-Pakete, Stufe 1: 26 / 47 / 25 / 2** `[U]`. Gerechnet, nicht gespielt: der Spieler nimmt die beste von drei Optionen, daran ist es geeicht.

| Beste Option im Paket | gewöhnlich | selten | episch | legendär |
|---|---|---|---|---|
| heute | 24 % | 45 % | 26 % | 4,5 % |
| neu, mit 10 % Aufstieg | 23 % | 45 % | 27 % | 4,5 % |

Alle Gewichte stehen in `CardPack.SHOP_WEIGHTS`/`SHOP_SHIFT` und `ModulePack.SHOP_GRADE_WEIGHTS`/`SHOP_GRADE_SHIFT`, alle `[U]`. Zahlen, Material, Seelen und Module sind an der besten Option der alten Pakete geeicht, je Laden-Stufe; Sonder am alten Durchschnittspreis.

| Preis `[U]` | gewöhnlich | selten | episch | legendär |
|---|---|---|---|---|
| Zahlen | 6 | 12 | 20 | 34 |
| Material | 8 | 15 | 24 | 38 |
| Sonder | – | 18 | 25 | 34 |
| Seelen | 20 | 32 | 50 | 76 |
| Module | 10 | 14 | 19 | – |

- Jeder Zahlen- und Material-Preis liegt über dem losen Stempel (`Pack.RARITY_PRICES`): bezahlt wird die Wahl.
- Der mittlere Auslage-Preis steigt um etwa 23 % (Zahlen 10,5 → 12,9; Material 12,9 → 15,9). Dafür weiß der Spieler vorher, was er bekommt, und kann schwache Pakete liegenlassen.
- Die alten Modul-Gewichte (rund 71 / 22 / 7) hätten Modul-Pakete klar geschwächt: ein altes gewöhnliches Paket enthielt oft ein seltenes Modul, ein neues nie. Darum 17 / 64 / 19. Legendäre Module gibt es nur im Schwarzmarkt.

## 4. Aussehen
Regel aus Runde 2: jede Hülle ist ein Gegenstand, den man herstellen und verkaufen könnte (Karton, Folie, Acryl, Samt, eloxiertes Metall); Neon nur als Akzent daran. Heutiger Grundriß (etwa 5,4 × 3,6 Welt). Die Seltenheit ist immer METALL: Stahl, Blau, Violett, Gold.

Gewählt ist Entwurf C, **Echte Waren** (Bild `C2_seltenheit_stark.png`: jede Sorte in jeder Seltenheit). Die SILHOUETTE nennt die Sorte, BESCHLAG und LICHT die Seltenheit. Verworfen: A versiegelte Schachtel, B Acryl-Kassette.

| Sorte | Ware | Beschlag in der Seltenheit |
|---|---|---|
| Zahlen | versiegeltes Kartenspiel mit Augen | Banderole, zwei Eckbleche |
| Material | Juwelier-Etui mit drei Steinen | Banderole, Rahmen des Fachs |
| Sonder | Zigarrenrohr mit Stern | Kappe, Banderole, Endring |
| Seelen | liegender Flakon mit glühender Essenz | Kappe, Kragen, Bodenplatte |
| Module | Antistatik-Schale mit Chip | Banderole, zwei Eckbleche |

| Seltenheit | Metall | Licht |
|---|---|---|
| Gewöhnlich | Stahl | keines |
| Selten | blau | Lichtkanten am Beschlag, schmaler Schein unter der Ware |
| Episch | violett | dasselbe, heller und breiter |
| Legendär | Gold | am breitesten, dazu leuchtet das Siegel (wo die Ware eines trägt) |

- Der Schein liegt nur RINGS UM die Ware; durch Glas gesehen färbte er die Essenz des Flakons um.
- Zeichen: Zahlen AUGEN (der Stempel legt Augen auf; das Kreuz las als Apotheke), Material Steine, Sonder Stern, Seelen Kern, Module Chip.
- Die Bilder sind Pfadverfolgung. `gl_compatibility` kann echte Lichtbrechung so nicht: Glas (Flakon, Schale) und Steine werden im Spiel einfacher. In den Wannen der Theke geprüft (`tools/godot_pack_goods_probe.gd`, Bilder `paket_waren_2026-12-21/`): Sorte und Seltenheit lesen bei 1280 × 720.
- **Sonder wird orange**: heute sind Sonder, Seelen und Episch alle violett. Die Farbe wandert überall mit (Riegel, Lager, Hub).
- Schärpe, Prägefolie, Sichtfenster und Punkte sterben; nur Legendär behält den Schimmer.

## 5. Gebaut
- **Regeln**: `CardPack`, `ModulePack`, `Pack.by_type(…, kind)`, `Pack.special_by_key`, `DiceOffer`, `ShopStock`, `SideBet.reward_pack_rarity` (die teuerste bezahlbare Seltenheit). Gleiche Seeds geben ein anderes Regal. `tools/sim/` ist mitgezogen, nicht gelaufen.
- **Hinterzimmer**: `CardPack.secret`, alle drei ab selten, Schwarzmarkt-Seelen eingeschlossen; außen selten.
- **Körper**: `CardPackView` bewegt, `PackGoodsBody` zeigt; das Modul-Paket öffnet über den Glasdeckel. Die Modelle sind in der Höhe gestaucht (`HEIGHTS`), damit die Wannen der Theke flach bleiben.
- **Sonder ist orange**: `StampStoreView.COLORS`, `StampStick.DECK_COLORS`.

## 6. Offen
1. Preise und Gewichte sind ungespielt.
2. Zwei epische Laden-Module: jedes epische Modul-Paket zeigt sicher eines davon.
3. Epischer Flakon ist violett auf violett.
