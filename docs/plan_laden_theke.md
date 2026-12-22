# Plan: Der LADEN als THEKE (Spieler-Entscheid 2026-12-08)

Gebaut. Rechts der Charms steht das PATCH-FELD mit EINEM Platz (`SecretShopView.PATCHES` = `ShopStock.PATCH_FIELD`, Wanne `patch0` über dem hohen Schild `patch_sign0` mit Expansion, Preis, Patch in seiner Seltenheit und Wirkung; `docs/plan_apparate_und_topf.md`); Deals gibt es nicht mehr, die Runde legt sich mit dem ersten Wurf bzw. der Boss-Entscheidung fest.

Der Laden verläßt den Hub und wird EIN festes Bauteil des Tisches, zusammen mit dem
Schwarzmarkt. Vorlage ist der Blender-Entwurf „A · Theke“, Runde 2:
`tools/blender_shop_counter_refine.py` (baut auf `tools/blender_shop_counter_variants.py`),
Bilder `E:/Generated Images/Fumble/laden_theke_a_2026-12-08/` (`theke_offen.png`,
`theke_runde.png`, `theke_gemischt.png`, zwei Nahsichten). Wer umsetzt, sieht sich die fünf
Bilder zuerst an.

## 1. Die Idee

EINE Theke, zwei Kassen:

- **Das REGAL (Geld, grün)**: 3 Charms und 4 Pakete in festen Bahnen. Versiegelte Ware,
  Chancen. Offen nur zwischen den Runden, während der Runde sind seine ROLLTORE zu.
- **UNTER DER THEKE (Energie, violett)**: die drei Schubfächer des Schwarzmarkts. Bekannte
  Einzelstücke, Gewißheiten. Immer offen, wie heute.

Der Hub trägt keine Ladenseite mehr. Pakete öffnen weiter in der ÖFFNUNGS-ZONE der Werkstatt
(daran ändert diese Welle nichts).

## 2. Regeln (core/)

| Was | Heute | Neu |
|---|---|---|
| Charm-Plätze | 3 (`SHOP_CHARM_SLOTS`) | 3, unverändert |
| Paket-Plätze | 6, Art je Platz gewürfelt 3 : 2 : 1 | **4 feste BAHNEN**: Karten, Karten, Würfel, Module |
| Leere Regale | hintere zwei Plätze leer | Bahn 2 (zweite Karten-Bahn) und Bahn 4 (Module) leer |
| Sonder-Karte | ersetzt einen zufälligen belegten Platz | ersetzt eine zufällige belegte KARTEN-Bahn |
| Blättern | Seiten, vor und zurück, Gebühr ab $2 | **NACHSCHUB**: nur vorwärts, Gebühr ab $4 (`FLIP_FEE_BASE`, +1 je Mal, seit 2026-12-22, ungemessen); Gesperrtes bleibt, die übrige unverkaufte Ware wird ersetzt, verkaufte Plätze werden neu bestückt |
| Sortiment-Sperre | Taste im Kopf | je Ware per Rechtsklick (seit 2026-12-22), die Taste am Gehäuse sperrt oder löst alle |
| Schubfächer | 3, Rollen Charm / Sonderposten / Wildcard, Neuwurf 1 ⚡ je Fach, bestückt nur bei Laufbeginn | Rollen und Neuwurf unverändert; **ein verkauftes Fach wird nach jeder bestandenen Boss-Runde kostenlos neu bestückt** (unverkaufte bleiben liegen) |

- `GameRun.SHOP_PACK_PLACES` 4, neue Konstante der Bahnen (z. B. `SHOP_PACK_LANES`
  = [`LANE_CARDS`, `LANE_CARDS`, `LANE_DICE`, `LANE_MODULES`]), `shop_pack_kind_for(seat)`
  liefert die Bahn des Platzes; `SHOP_PACK_KIND_WEIGHTS` stirbt. Güte-, Stufen- und
  Größen-Würfe der Pakete bleiben, wie sie sind.
- Das Zurückblättern stirbt (`_on_page_back_pressed`, `page_back_button`, die Seitenzahl).
  Ob `spreads` als Liste bleibt oder zu EINEM stehenden Stand wird, entscheidet die Umsetzung;
  die Sortiment-Sperre und „Besitz sperrt“ müssen danach weiter gelten.
- Preise, Kaufwege (`buy_pack`, `purchase_*`, `buy_secret_offer`, `reroll_secret_offer`),
  Projektor- und Powerbank-Angebot bleiben unverändert.
- Der Simulator (`tools/sim/`) muß weiter laufen; wo er Plätze nach Art sucht, liest er die Bahnen.

## 3. Der Rundenfluß

- **Runde läuft** (ab dem ersten Wurf bis „Kassieren“): alle sieben Rolltore des Regals sind
  zu, die Schilder sagen bernstein „ZU“, das Display „RUNDE LÄUFT“, die Nachschub-Taste ist
  gesperrt. Kaufen am Regal ist unmöglich. Die Schubfächer verkaufen weiter.
- **Nach „Kassieren“**: der Laden würfelt sein Angebot (wie heute `ShopController.open()`),
  die Tore fahren gestaffelt auf, die Kamera fährt an die LADEN-Station.
- **„Fertig“** ist eine Stahl-Taste am Gehäuse. Der erste Druck schaltet die Runde weiter,
  genau wie heute (`_on_shop_closed`), und die Kamera fährt zur Grube; die Wurfgrube bleibt
  der zweite Ausgang.
- **Die Tore bleiben offen bis zum ersten Wurf der nächsten Runde bzw. zur Boss-Entscheidung** (das Fenster von
  `shop_reopen_allowed`). In dieser Zeit wird am Regal weiter gekauft, ohne neuen Wurf. Der
  Knopf „Laden“ im Hub-Fuß stirbt; wer zurück will, klickt den Laden an (Zoom auf die Station).
- Verkauft schließt das Tor seines Platzes („VERKAUFT“), Nachschub tauscht unter dem
  geschlossenen Tor (`ShopPlaceBody.restock` kann das schon).
- Das Wett-Ergebnis, das heute im Auskunfts-Band der Ladenseite steht (`bet_notice`), zeigt
  das Display des Ladens, solange nichts überfahren ist.

## 4. Der Körper

Grundriß: der heutige Schwarzmarkt (x 702–1752 Display-px, ab y 2002,3) wächst nach Bild-unten
in den freien Platz des Labors: **28,0 × 30,0 Welt** (1050 × 1125 px). Paßt es nicht, darf er
bis an den unteren Rand des freien Felds wachsen, aber nie breiter werden und kein fremdes
Möbel berühren.

Von hinten (Bild-oben) nach vorn:

1. **GEHÄUSE** mit schrägem Schirm über die ganze Breite: links das INFO-DISPLAY (das heutige
   `SecretShopInfoView`, es spricht jetzt für JEDE Ware des Ladens: Charm, Paket, Fach),
   rechts drei Tasten: NACHSCHUB samt Gebühr, die Sortiment-Sperre, FERTIG.
2. **CHARM-REIHE**: drei Wannen mit eigenem Rolltor, davor je ein Schild (links „CHARM“, in
   der Mitte die Seltenheits-Lampe, rechts der Preis grün). Der Charm steht darin wie heute
   im Laden: Diskette im tragbaren Projektor (`CharmProjectorView`) mit Hologramm.
3. **PAKET-REIHE**: vier Wannen mit eigenem Rolltor, davor je ein Schild (links der
   Bahn-Name KARTEN / KARTEN / WÜRFEL / MODULE, rechts der Preis grün).
4. **THEKENLEISTE**: niedrig, Lack mit Stahlkante, je Fach die Gravur „UNTER DER THEKE“
   violett, rechts die Kontaktleiste der Hub-Ader.
5. **DREI SCHUBFÄCHER** zum Spieler hin: das heutige Schubfach (`SecretShopBody`: Schale,
   Nase, Neuwurf-Taste, Preis violett mit Blitz), eingefahren bleibt nur die Nase an der
   Thekenfront, der Rest wird an der Front abgeschnitten (`secret_shop_skin.gdshader` kann das).

Schild-Zustände eines Regal-Platzes: Preis grün (zu teuer gedimmt) · „ZU“ bernstein ·
„VERKAUFT“ grau · „NACHSCHUB“ cyan.

**Maße** (EINE Größe je Ding: Ware schrumpft nie, die Fassung paßt sich an). Der Entwurf
rechnet mit Schubfach 9,2 + Nase 1,0, Leiste 1,0, Paket-Wanne 5,2 + Schild 1,0, Charm-Wanne
6,8 + Schild 1,0, Gehäuse 4,2. Der Projektor samt Kabel mißt aber 8,56 × 8,56, die
Charm-Wanne muß also tiefer werden. Reihenfolge, in der gespart wird:
(a) die Paket-Wanne auf das echte Stellplatz-Maß (`place_pad_size`, heute 5,96 × 3,97 Welt
plus Kragen), (b) die Paket-Schilder wandern AUF die Thekenleiste (Leiste = Schildreihe der
Pakete), (c) das Gehäuse wird flacher, solange das Display lesbar bleibt, (d) der Grundriß
wächst nach unten. Die Umsetzung mißt und schreibt die echten Zahlen in die CLAUDE.md.

**Wiederverwenden statt neu bauen**: `ShopPlaceBody` (Rolltor, `restock`, `settle_hard`) wird
zur Wanne mit Schild VORN statt Kopfteil hinten und trägt auch die Charm-Plätze (parametrisch
in Breite/Tiefe/Torhöhe; der schräge Kopf-Schirm stirbt). `SecretShopBody` behält die
Schubfächer und sein Display und bekommt Gehäuse-Tasten und Leiste dazu, oder ein neuer
`ShopCounterBody` (table/) setzt beide zusammen, was sauberer ist. `ShopController` bleibt
die Logik des Regals, ist aber keine Hub-Seite mehr: es malt nichts und MELDET Rechtecke und
Zustände (das `apron_bottom`-Muster, wie `SecretShopView`), unsichtbare Knöpfe tragen den Klick.
Der gemalte Kopf, Fuß, das Auskunfts-Band und die Charm-Karten der Ladenseite sterben.

## 5. Station, Kamera, Bedienung

- Die Station `CameraRig.Mode.SECRET_SHOP` wird zur LADEN-Station (umbenennen in `SHOP`,
  wenn es sauber geht) und rahmt den ganzen Grundriß; die Kamera steht dort still.
- **Sichtbar heißt bedienbar** bekommt EINE Ausnahme statt der alten Schwarzmarkt-Ausnahme:
  gekauft, neu gemischt, nachgeschoben und „Fertig“ gedrückt wird nur an der LADEN-Station;
  aus der Ferne wird der Klick zum Zoom. Hover und Display antworten überall.
- Deck: der Laden steht wie der Schwarzmarkt ohne ruhiges Feld und ohne Bestückungsdruck auf
  der Massefläche (`PcbDeckView.KIND_MARKET`), die Hub-Ader mündet in die Kontaktleiste der
  Thekenleiste.
- Bewegungs-Gesetz unverändert: Paket-Hüllen und Disketten fliegen gekauft im Trage-Bogen
  von ihrem neuen Platz aus, Lichtware der Schubfächer startet an der Thekenfront.
- Was in `scene_root` den Laden als Hub-Seite behandelt (Seitenwechsel, `_shop_pack_*`
  an Hub-Rechtecken, Charm-Projektoren des Ladens am Hub, der Knopf „Laden“), zieht an die
  Theke um. Der Hub zeigt in der Ladenphase seine Startseite.

## 6. Wellen

1. **Regeln**: Bahnen, vier Plätze, Leere Regale, Sonder-Karte, Nachschub nur vorwärts,
   Fach-Auffüllung nach der Boss-Runde; Unit-Tests dazu.
2. **Körper und Fenster**: `ShopPlaceBody` als Wanne mit Schild, Theken-Körper, das meldende
   Laden-Fenster am neuen Ort, Display für jede Ware, Tasten; Integrations-Tests.
3. **Fluß in `scene_root`**: Umzug vom Hub, Tore im Rundentakt, Station und Kamera,
   Bedien-Ausnahme, Flüge von den neuen Plätzen, harte Wege (Laufwechsel).
4. **Aufräumen**: tote Ladenseite, tote Konstanten und Tests, Lexikon-Texte, CLAUDE.md
   (Wurzel, `scripts/ui/`, `scripts/table/`, `scripts/core/`), Sichtprobe
   `tools/godot_shop_counter_probe.gd` → `E:/Generated Images/Fumble/laden_theke_spiel_2026-12-08/`
   (offen, Runde läuft, gemischt, Übersicht des ganzen Tischs).

## 7. Fertig heißt

- Suite grün ohne `Ignoring`/`Parse Error`, Spiel bootet kopflos.
- Ein Lauf spielt durch: Runde (Tore zu, Fach kaufbar) → Kassieren (Tore auf) → Charm,
  Karten-, Würfel- und Modul-Paket kaufen → Nachschub → Fertig → erster Wurf (Tore zu).
- Die Sichtprobe zeigt die Theke im Spiel in den drei Zuständen; keine Ware ragt aus ihrer
  Wanne oder durch ein Tor, kein Schild ist von der Hub- und der Laden-Kamera verdeckt.
- Offene Punkte und jede Abweichung vom Plan stehen im Abschlußbericht.
