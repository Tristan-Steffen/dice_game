class_name PackFit
## Was die Optionen eines geöffneten Pakets für DIESEN Lauf bedeuten - kurze Zeilen, nur gelesen.

## Je Option ihre eigene Zeile ("" = nichts zu sagen).
static func notes(run: GameRun, choice: PackChoice) -> Array[String]:
	var out: Array[String] = []
	if run == null or choice == null:
		return out
	for option: Variant in choice.options:
		out.append(note(run, option as Pack))
	return out

static func note(run: GameRun, pack: Pack) -> String:
	if run == null or pack == null:
		return ""
	if pack.essence_id != "":
		return _essence_note(run, pack.essence_id)
	var material := material_of(pack)
	if material == "":
		return ""
	var faces := 0
	for die in run.owned_pool:
		faces += die.materials.count(material) if die != null else 0
	return "Liegt noch auf keiner Seite" if faces == 0 \
		else "Liegt schon auf %d %s" % [faces, "Seite" if faces == 1 else "Seiten"]

## Der Bestand, der für ALLE Optionen gilt: Würfel ohne Essenz ("" bei Stempeln).
static func stock(run: GameRun, choice: PackChoice) -> String:
	if run == null or choice == null or not choice.is_souls():
		return ""
	var bare := 0
	for die in run.owned_pool:
		bare += 1 if die != null and die.essence_id == "" else 0
	if bare == 0:
		return "Alle Würfel tragen schon eine Essenz; die neue ersetzt die alte."
	return "%d von %d Würfeln tragen noch keine Essenz." % [bare, run.owned_pool.size()]

## Das Material eines Stempels ("" = kein Material-Stempel).
static func material_of(pack: Pack) -> String:
	if pack == null or pack.stamp == null or pack.stamp.size() == 0:
		return ""
	var cell := pack.stamp.cell_at(0)
	return String(cell["id"]) if StampNet.kind_of(cell) == StampNet.KIND_MATERIAL else ""

## Zustandsabhängige Essenzen rechnen ihren besten Fall aus, die übrigen nennen ihre Zwillinge.
static func _essence_note(run: GameRun, id: String) -> String:
	match id:
		Essence.ACETYLENE:
			var parts := 0
			for row: int in run.combo_parts:
				parts = maxi(parts, ComboPartEffects.part_count(run.combo_parts[row]))
			return "Noch kein Modul gesteckt" if parts == 0 \
				else "Deine beste Reihe: +%d Basis" % EssenceEffects.combo_part_base(id, parts)
		Essence.CYANIDE:
			var gold := _best_faces(run, func(m: String) -> bool: return m == DieMaterial.GOLD)
			return "Noch keine Gold-Seite" if gold == 0 \
				else "Bester Würfel: %d Gold-%s" % [gold, "Seite" if gold == 1 else "Seiten"]
		Essence.VARNISH:
			var faces := _best_faces(run, func(m: String) -> bool: return m != "")
			return "Noch keine Material-Seite" if faces == 0 \
				else "Bester Würfel: %d Material-%s" % [faces, "Seite" if faces == 1 else "Seiten"]
		Essence.SOLAR_WIND:
			var blocks := {}
			for i in run.owned_pool.size():
				if run.owned_pool[i].essence_id != "":
					blocks[run.block_of(i)] = int(blocks.get(run.block_of(i), 0)) + 1
			var most := 0
			for block: int in blocks:
				most = maxi(most, int(blocks[block]))
			return "Noch kein Würfel mit Essenz" if most == 0 else "Bester Block: %d mit Essenz" % most
	var twins := 0
	for die in run.owned_pool:
		twins += 1 if die != null and die.essence_id == id else 0
	return "" if twins == 0 else "Schon in %d %s" % [twins, "Würfel" if twins == 1 else "Würfeln"]

static func _best_faces(run: GameRun, counts: Callable) -> int:
	var best := 0
	for die in run.owned_pool:
		var n := 0
		for material in die.materials:
			n += 1 if counts.call(material) else 0
		best = maxi(best, n)
	return best
