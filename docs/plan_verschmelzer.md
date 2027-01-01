# Der Verschmelzer (Werkstatt)

**Überholt durch `plan_werkstatt_register.md`.**

Drei Stempel derselben Sorte und Seltenheit werden sofort EIN zufälliger Stempel der nächsten Seltenheit.
Zweck: Überschuß aus der Beute verwerten. Ab etwa Etappe 3 sind die Prägungen je Besuch knapp, nicht die Stempel.

## Regeln
- Nur unter sich: drei Zahlen, drei Material oder drei Essenzen (Nutzer). Der Sonderbestand nie (Nutzer).
- Das Ergebnis kommt sofort, ohne Paket und ohne Wahl (Nutzer): Form, Wert, Material und Essenz fallen zufällig. Vorher steht nur seine Seltenheit fest.
- Höchstens episch (`GameRun.MERGE_TOP`): epische und legendäre nimmt er nicht. Legendäres bleibt Fund. (gewählt, ungespielt)
- Ein Zahlen- oder Material-Stempel aus dem Verschmelzer hat genau EINE Ladung, auch mit der Aufwertung „Mehr Ladung“. Sonst gäbe man drei fast leere her und bekäme mehr Prägungen zurück. Augen und Größe der Aufwertungen zählen. (gewählt)
- Kostenlos, beliebig oft, solange der Laden offen ist; in der Etappe zu wie die Bank. (gewählt)
- Restladungen der drei sind egal.

## Bedienung
- Der Verschmelzer steht rechts zwischen ENDZIFFER und FERTIG: drei Schlitze wie im Lager, darunter die Taste VERSCHMELZEN.
- Rechtsklick auf einen Stempel im Lager steckt ihn hinein, der Linksklick bleibt der Leser. Klick auf einen Schlitz schickt ihn heim.
- Der erste legt Sorte und Seltenheit fest, Fremdes wird mit Grund abgewiesen. Mit dreien leuchtet die Taste in der Farbe der nächsten Seltenheit.
- Die drei brennen in ihren Schlitzen aus, das Ergebnis steigt aus dem mittleren und fliegt ins Lager. Der Info-Schirm zeigt es, solange der Zeiger auf dem Verschmelzer steht.

## Bau
- `GameRun.merge_refusal`, `merge_error`, `merge_packs` (bucht zuerst und atomar; das Ergebnis geht vor den wartenden Lieferungen ins Lager).
- `StampMergerView` (ui/, Kind der Bank) führt die drei uids und die Taste; der Körper ist ein `StampStoreBody` mit einer Reihe zu drei Plätzen, die Fassung der Taste baut `PressBenchBody`.
- scene_root: `_sync_merger` je Bild, `_merger_hard` der harte Weg.
