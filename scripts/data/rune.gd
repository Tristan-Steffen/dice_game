class_name Rune
extends Resource
## Eine Rune: ein in die Würfelschale geätztes Zeichen. Jeder Würfel ist um einen
## Funken rohen Lichts gegossen - denselben Stoff, den das Casino als Energie
## abfüllt. Die Gravur schneidet das Zeichen so tief in die Schale, dass es den
## Funken anzapft: das Kernlicht sammelt sich in der Rille und tritt entlang der
## Figur aus. Die TÖNUNG ist die Wirkung - ein Kern, sechs Farben, sechs Effekte.
##
## Nur Anzeige-Infos; die Wirkung löst RuneEffects über die id auf. Max. 1 Rune
## je Seite - Ausnahme ist der Vakuum-Würfel (siehe DieDefinition.second_runes).
## Zeitliche Signatur: die Essenz glüht DAUERND und gleichmäßig, eine Rune ATMET in
## Ruhe und flammt im Moment ihres Feuerns um ein Vielfaches auf.

# --- Zeichen: echte Futhark-Runen, die Figur IST die Erkennungsmarke ---
const GLYPH_EHWAZ := "glyph_ehwaz"      # ᛖ das Gespann
const GLYPH_ALGIZ := "glyph_algiz"      # ᛉ Schutz
const GLYPH_JERA := "glyph_jera"        # ᛃ Jahr, Ernte
const GLYPH_PERTHRO := "glyph_perthro"  # ᛈ Losbecher

# --- Runen-ids (Single Source of Truth) ---
const ECHO := "echo"        # Echo: +1 Auslösung
const SHIELD := "shield"    # Schild: mindert Augen-Verluste der Seite um 3
const HARVEST := "harvest"  # Ernte: die genommene Kombination wächst um 20 % der Augen
const LOT := "lot"          # Los: +1 Glück, einmal je Runde

const NONE := ""

@export var id: String = ""
@export var display_name: String = ""
## Kurzwirkung für Karten und Hover-Zeilen ("+1 Auslösung").
@export var short: String = ""
@export var description: String = ""
## Klasse: Wertung, Schutz, Wachstum oder Glück - reine Flavor-
## Einordnung für die Anzeige, die Wirkung hängt an der id.
@export var kind: String = ""
## Tönung des Zeichens - die TÖNUNG IST die Wirkung (Ernte trägt das Cyan der Basis).
@export var tint: Color = Color.WHITE
## Zeichen dieser Rune (Schluessel in glyph_lines).
@export var glyph: String = GLYPH_EHWAZ

# --- Bewegungsarten (Schlüssel in die_rune.gdshader) ---
const MOTION_ECHO := 0      # Echo: eine Bande wandert, der Blitz wiederholt sich
const MOTION_SCATTER := 1   # Ernte: kein Lauf, nur Glitzern an Ort und Stelle
const MOTION_EMBER := 2     # Schild: Glut kriecht die Strahlen hoch und zurück
const MOTION_SPARK := 3     # Los: ein Kopf läuft die Bahn und verlässt sie
const MOTION_INTAKE := 4    # Vakuum: die Naht saugt sich zu, statt zu strahlen

## Die BLOOM-SCHWELLE des Renderers. Data-Cells und Gruben-Licht messen ihr
## Ruhelicht daran - der Wert ist gemeinsames Gut, keine Runen-Zahl.
const IDLE_CEILING := 0.95

## DIE RUHE-REGEL, gekippt am 2026-09-11 (Spieler: "viel zu schwach, es sollte von
## der Distanz einfach zu erkennen sein"): eine Rune DARF in Ruhe blühen. Bis dahin
## galt das Gegenteil - der Preis war eine Naht, die auf Grubendistanz gar nicht
## existierte. Was sie jetzt bändigt, ist kein Deckel, sondern der ABSTAND: der
## Ausbruch überstrahlt die Ruhespitze um FLARE_RATIO, sonst liest das Feuern nicht
## mehr als Ereignis. Unter IDLE_GLOW bleibt keine Naht.
const IDLE_GLOW := 0.90
const FLARE_RATIO := 2.2

## Bewegungsart im Shader.
@export var motion: int = MOTION_ECHO
## Kernfarbe im heißen Faden (die Naht selbst trägt tint).
@export var core: Color = Color.WHITE
## Ruhe-Schimmern: Grundwert und Spitze. Beide liegen ÜBER der Bloom-Schwelle -
## bei ECHO und SPARK trägt idle_low fast die ganze Naht, also entscheidet ER, ob
## die Rune auf Distanz liest.
@export var idle_low: float = 1.20
@export var idle_high: float = 2.40
## Sekunden für einen vollen Ruhe-Durchlauf.
@export var idle_period: float = 4.2
## Spitzenwert im Ausbruch. Weit über 1: der Ausbruch SOLL bloomen.
@export var flare_peak: float = 3.0
## Anteil des harten Kerns an der Naht; der Rest ist weicher Hof. Das ist unser
## Gegenstück zur Pulverkörnung des Kintsugi-Goldes - matt oder glänzend.
@export var core_share: float = 0.55
## Angenommenes Hof-Band in Ruhe und sein Faktor im Ausbruch. Der Ausbruch liest
## auf Übersichts-Distanz über BREITE, nicht über Helligkeit: eine Naht ist dort
## ~1 px, und Helligkeit allein bleibt ein Subpixel-Punkt.
@export var halo_width: float = 0.70
@export var halo_flare: float = 2.8
## Gerichtetes Ausbluten des Hofs in UV.
@export var halo_bias: Vector2 = Vector2.ZERO

static func _make(rune_id: String, name: String, short_text: String, desc: String,
		kind_text: String, tint_color: Color, glyph_id: String) -> Rune:
	var rune := Rune.new()
	rune.id = rune_id
	rune.display_name = name
	rune.short = short_text
	rune.description = desc
	rune.kind = kind_text
	rune.tint = tint_color
	rune.glyph = glyph_id
	return rune

static func echo() -> Rune:
	var rune := _make(ECHO, "Echo", "+1 Auslösung",
		"Wird diese Seite gewertet, hallt sie nach: der Würfel löst einmal zusätzlich aus.",
		"Wertung", Color(1.0, 1.0, 1.0), GLYPH_EHWAZ)
	rune.motion = MOTION_ECHO
	rune.core = Color(1.0, 1.0, 1.0)
	# Die farblose der vier: sie liest über Helligkeit, nicht über den Ton.
	rune.idle_low = 1.30
	rune.idle_high = 2.50
	rune.idle_period = 4.2
	rune.flare_peak = 6.0
	rune.core_share = 0.55
	rune.halo_width = 0.70
	rune.halo_flare = 3.0
	return rune

static func shield() -> Rune:
	var rune := _make(SHIELD, "Schild", "Augen-Verlust −3",
		"Verliert diese Seite Augen, verliert sie 3 weniger. Stapelt sich mit jedem weiteren Schild und Stickstoff.",
		"Schutz", Color(1.0, 0.38, 0.08), GLYPH_ALGIZ)
	rune.motion = MOTION_EMBER
	rune.core = Color(1.0, 0.84, 0.55)
	# Höchster Ruhe-Boden: der Schild ist ein Zustand, kein Ereignis.
	rune.idle_low = 1.45
	rune.idle_high = 2.60
	rune.idle_period = 2.4
	rune.flare_peak = 6.0
	rune.core_share = 0.25
	rune.halo_width = 0.80
	rune.halo_flare = 2.6
	return rune

static func harvest() -> Rune:
	var rune := _make(HARVEST, "Ernte", "Kombination +20 % der Augen",
		"Wird diese Seite gewertet, wächst die genommene Kombination dauerhaft um 20 % ihrer Augen (aufgerundet) an Basispunkten. Einmal je Zug.",
		"Wachstum", Color(0.35, 0.95, 1.0), GLYPH_JERA)
	rune.motion = MOTION_SCATTER
	rune.core = Color(0.85, 1.0, 1.0)
	rune.idle_low = 1.20
	rune.idle_high = 2.40
	rune.idle_period = 3.1
	rune.flare_peak = 5.4
	rune.core_share = 0.35
	rune.halo_width = 0.78
	rune.halo_flare = 2.5
	return rune

static func lot() -> Rune:
	var rune := _make(LOT, "Los", "+1 Glück je Runde",
		"Wird diese Seite gewertet, fällt ihr Los: +1 Glück, dauerhaft. Höchstens einmal je Runde.",
		"Glück", Color(0.62, 1.0, 0.42), GLYPH_PERTHRO)
	rune.motion = MOTION_SPARK
	rune.core = Color(0.9, 1.0, 0.82)
	rune.idle_low = 1.15
	rune.idle_high = 2.70
	rune.idle_period = 2.6
	rune.flare_peak = 7.0
	rune.core_share = 0.80
	rune.halo_width = 0.68
	rune.halo_flare = 3.5
	return rune

## Profil des Vakuum-Würfels: keine eigene id, sondern die Umkehrung, die JEDEN
## Rune eines solchen Würfels überschreibt - Licht fällt hinein statt heraus.
## Der violette Saum ist nicht Zierrat: eine schwarze Naht auf schwarzer Seite
## existiert ohne ihn schlicht nicht.
static func vacuum_profile() -> Rune:
	var rune := _make(NONE, "Vakuum", "", "", "", Color(0.02, 0.02, 0.04), GLYPH_EHWAZ)
	rune.motion = MOTION_INTAKE
	rune.core = Color(0.55, 0.35, 0.85)
	rune.idle_low = 0.75
	rune.idle_high = 0.95
	rune.idle_period = 5.0
	rune.flare_peak = 1.10
	rune.core_share = 0.90
	rune.halo_flare = 1.0
	return rune

## Naht-Farbe für den Shader: derselbe Farbton wie tint, aber auf max == 1
## normiert. So heißt "energy" in jedem Profil dasselbe (die hellste Komponente),
## und die Ruhe-Regel ist über alle Tönungen hinweg vergleichbar.
func normalized_seam() -> Color:
	var peak := maxf(tint.r, maxf(tint.g, tint.b))
	if peak <= 0.0:
		return Color(1, 1, 1)
	return Color(tint.r / peak, tint.g / peak, tint.b / peak)

## Anzeige-Profil einer Seite: die Essenz schlägt die Rune, weil der Vakuum-
## Würfel jeden Bruch schwarz macht (RuneEffects.glyph_color folgt derselben Regel).
static func profile_for(rune_id: String, essence_id: String) -> Rune:
	if essence_id == Essence.VACUUM:
		return vacuum_profile()
	return by_id(rune_id)

## Kanonische Registrierung aller Runen.
static func all() -> Array[Rune]:
	return [echo(), shield(), harvest(), lot()]

static func by_id(rune_id: String) -> Rune:
	for rune in all():
		if rune.id == rune_id:
			return rune
	return null

static func is_valid_id(rune_id: String) -> bool:
	return by_id(rune_id) != null

## Tönung zur id - Schwarz ohne Rune. Der Vakuum-Würfel überschreibt das später
## ohnehin: seine Runen sind schwarz, er saugt das Kernlicht nach innen.
static func tint_for(rune_id: String) -> Color:
	var rune := by_id(rune_id)
	return rune.tint if rune != null else Color.BLACK

## Kurz-Erklärzeile fürs Hover-Feld ("" ohne Rune): «Name» (Klasse): Wirkung.
static func hint(rune_id: String) -> String:
	var rune := by_id(rune_id)
	if rune == null:
		return ""
	return "%s (%s): %s" % [rune.display_name, rune.kind, rune.short]

## Wie ein zweiter/dritter Rune derselben Seite seinen Platz findet: dieselbe
## Figur, INEINANDER. Eine Grundform gespiegelt wäre sie selbst - der Platz
## staffelt darum die GRÖSSE statt der Lage. Mehr als eine trägt nur das Vakuum.
## Weiter nach innen geht es nicht: die Ziffer deckt die Mitte, und was ganz hinter
## ihr liegt, ist kein Zeichen mehr - der dritte Platz zeigt darum nur noch, was
## links und rechts der Zahl vorbeiläuft.
const SLOT_SCALES: Array[float] = [1.0, 0.72, 0.48]

## Maßstab eines Platzes - ein unbekannter Platz fällt auf den ersten zurück.
static func slot_scale(slot: int) -> float:
	return SLOT_SCALES[slot] if slot >= 0 and slot < SLOT_SCALES.size() else SLOT_SCALES[0]

## Ein Figur-Punkt an seinem Platz. EINE Funktion für Seite UND Netz: der Kasten
## ist beide Male die volle Fläche, und der Platz schrumpft um ihre Mitte.
static func place(point: Vector2, slot: int) -> Vector2:
	return CENTER + (point - CENTER) * slot_scale(slot)

## Rand, den jedes Zeichen auf der SEITE frei lässt - er trägt den Hof
## (RuneTextures.FIELD), damit der Ausbruch nicht am Seitenrand abgeschnitten
## wird. Alle Figuren leben deshalb in [MARGIN, 1 - MARGIN]².
const GLYPH_MARGIN := 0.06

## Mitte der Seite - jede Grundform liegt um sie.
const CENTER := Vector2(0.5, 0.5)

## Punkt auf dem Kreis um CENTER (Grad, 0 = OBEN, im Uhrzeigersinn).
static func _spoke(radius: float, turn: float) -> Vector2:
	var phi := deg_to_rad(turn)
	return CENTER + Vector2(radius * sin(phi), -radius * cos(phi))

## Gerader Strich; over verlängert ihn über sein Ende hinaus.
static func _stroke(from: Vector2, to: Vector2, over := 0.0) -> PackedVector2Array:
	return PackedVector2Array([from, to + (to - from).normalized() * over])

## Das Zeichen als normierte Polylinien in SEITEN-Koordinaten (0..1 über die ganze
## Seite), x nach rechts, y nach UNTEN. Seit den GERITZTEN RUNEN (Spieler-Wahl
## 2026-11-19) ist jede Figur aus GERADEN Strichen geschnitten, die über ihre Ecken
## hinauslaufen dürfen - Stäbe und Zweige statt geschlossener Grundformen. Was sie
## trennt, ist die SILHOUETTE, nicht die Farbe: auf einer Material-Seite kann der
## Ton der Rune dem der Fläche gleichen. Die Figur läuft HINTER der Ziffer durch.
## EINE Quelle für Würfelnetz und 3D-Auflage; wohin ein zweiter Rune kommt, sagt
## SLOT_SCALES. Die Reihenfolge der Striche ist die Laufrichtung der Bewegung.
##
## Jede Figur reicht bis GLYPH_RADIUS: eine kleinere läse als zweite Größe statt als
## zweites Zeichen. Sie ist NIE eine Funktion des Seitenwerts.
const GLYPH_RADIUS := 0.44

static func glyph_lines(glyph_id: String) -> Array[PackedVector2Array]:
	match glyph_id:
		GLYPH_EHWAZ:
			# ᛖ: zwei Stäbe, oben zum M verbunden - das Gespann.
			return [PackedVector2Array([Vector2(0.18, 0.94), Vector2(0.18, 0.06),
				Vector2(0.5, 0.40), Vector2(0.82, 0.06), Vector2(0.82, 0.94)])]
		GLYPH_ALGIZ:
			# ᛉ: ein Stab, zwei Zweige nach OBEN - die abwehrende Hand.
			return [_stroke(Vector2(0.5, 0.06), Vector2(0.5, 0.94)),
				_stroke(Vector2(0.5, 0.52), Vector2(0.14, 0.10)), _stroke(Vector2(0.5, 0.52), Vector2(0.86, 0.10))]
		GLYPH_JERA:
			# ᛃ: zwei versetzte Winkel - Saat und Ernte.
			return [PackedVector2Array([Vector2(0.44, 0.06), Vector2(0.14, 0.30), Vector2(0.44, 0.54)]),
				PackedVector2Array([Vector2(0.56, 0.46), Vector2(0.86, 0.70), Vector2(0.56, 0.94)])]
		GLYPH_PERTHRO:
			# ᛈ: ein Stab, oben und unten je ein Winkel nach rechts - der liegende Losbecher.
			return [_stroke(Vector2(0.24, 0.06), Vector2(0.24, 0.94)),
				PackedVector2Array([Vector2(0.24, 0.06), Vector2(0.54, 0.34), Vector2(0.84, 0.08)]),
				PackedVector2Array([Vector2(0.24, 0.94), Vector2(0.54, 0.66), Vector2(0.84, 0.92)])]
	return []

## Strichstärke je Polylinie: jeder Strich einer Rune ist gleich tief geritzt.
static func glyph_weights(glyph_id: String) -> PackedFloat32Array:
	var weights := PackedFloat32Array()
	weights.resize(glyph_lines(glyph_id).size())
	weights.fill(1.0)
	return weights

## Der Kasten, in dem eine Figur WIRKLICH liegt (Seiten-Koordinaten, leer =
## unbekanntes Zeichen). Auf dem 3D-WÜRFEL zählt er nicht - dort läuft die Figur
## um eine Ziffer herum, und die Mitte gehört ihr. Auf KARTE und WÜRFELNETZ zieht
## der Kasten sich auf die ganze Kachel (das Netz seit 2026-09-11, die Ziffer
## liegt dort über der Figur), sonst
## verschenkte eine Prägenetz-Zelle den leeren Kranz (gemessen: eine Rune stand
## als 3-px-Strich am Rand einer 34-px-Zelle).
static func glyph_bounds(glyph_id: String) -> Rect2:
	if _bounds_cache.has(glyph_id):
		return _bounds_cache[glyph_id]
	var box := Rect2()
	var first := true
	for line: PackedVector2Array in glyph_lines(glyph_id):
		for point in line:
			box = Rect2(point, Vector2.ZERO) if first else box.expand(point)
			first = false
	_bounds_cache[glyph_id] = box
	return box

static var _bounds_cache: Dictionary = {}

## Ein Figur-Punkt, auf seinen eigenen Kasten normiert (0..1 je Achse) - der Weg
## auf die Karte. Ein platter Kasten wird dabei gestreckt: die Figuren, die das
## trifft, bestehen ohnehin nur aus Strichen längs dieser Achse.
static func fit_to_bounds(point: Vector2, box: Rect2) -> Vector2:
	if box.size.x <= 0.0 or box.size.y <= 0.0:
		return point
	return (point - box.position) / box.size

## Alle Zeichenschlüssel - der Bake und der Geometrie-Test laufen darüber.
static func all_glyphs() -> Array[String]:
	return [GLYPH_EHWAZ, GLYPH_ALGIZ, GLYPH_JERA, GLYPH_PERTHRO]
