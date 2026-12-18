extends SceneTree
## Sichtprobe der EXPANSIONS (2026-12-17): das Feld am echten Tisch aus der Gruben-Kamera, dazu auf einer
## Bühne abseits des Tisches alle neun Maschinen nah, Deckel, Andocken, Tausch und liegende Kacheln. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 2400 \
##     --script tools/godot_expansion_probe.gd
## Bilder: E:/Generated Images/Fumble/expansions_godot_2026-12-17/

const OUT := "E:/Generated Images/Fumble/expansions_godot_2026-12-17/"
const FIELD_CENTER := Vector3(0.0, 0.0, 24.1)
const STAGE := Vector3(0.0, 0.0, 400.0)

var game: Node
var cam: Camera3D
var field: ExpansionFieldBody
var stage_field: ExpansionFieldBody
var bodies: Array[ExpansionBody] = []
var dock_body: ExpansionBody
var swap_body: ExpansionBody
var tiles: Array[PatchTileBody] = []
var started := false
var step := 0
var wait := 0
var start_ms := 0

static func arc(cx: float, cy: float, rx: float, ry: float, a0: float, a1: float, n := 20) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in n + 1:
		var a := deg_to_rad(lerpf(a0, a1, float(k) / n))
		out.append(Vector2(0.5 + (cx + rx * cos(a)) * 0.5, 0.5 + (cy + ry * sin(a)) * 0.5))
	return out

static func poly(pts: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(Vector2(0.5 + p[0] * 0.5, 0.5 + p[1] * 0.5))
	return out

## Zeichen wie im Entwurf, im Einheitsquadrat (y Bild-oben).
static func glyphs(id: String) -> Array:
	match id:
		"kette":
			return [arc(-0.3, -0.3, 0.42, 0.26, 45, 405, 24), arc(0.3, 0.3, 0.42, 0.26, 45, 405, 24)]
		"muenze":
			return [arc(0, 0, 0.82, 0.82, 0, 360, 30), poly([[0, 0.56], [0, -0.56]]), arc(0, 0.2, 0.26, 0.2, 30, 270, 12)]
		"ziel":
			return [arc(0, 0, 0.56, 0.56, 0, 360, 30), poly([[0, 0.34], [0, 0.92]]), poly([[0, -0.34], [0, -0.92]]),
				poly([[0.34, 0], [0.92, 0]]), poly([[-0.34, 0], [-0.92, 0]])]
		"ruecklauf":
			return [arc(0, 0, 0.7, 0.7, 60, 350, 28), poly([[0.02, 0.92], [0.36, 0.62], [0.06, 0.28]])]
		"schild":
			return [poly([[0, 0.84], [0.66, 0.58], [0.62, -0.06], [0.4, -0.48], [0, -0.84], [-0.4, -0.48], [-0.62, -0.06],
				[-0.66, 0.58], [0, 0.84]])]
		"pfeil":
			return [poly([[0, -0.8], [0, 0.76]]), poly([[-0.5, 0.26], [0, 0.8], [0.5, 0.26]]), poly([[-0.6, -0.8], [0.6, -0.8]])]
	return [poly([[-0.66, -0.66], [0.66, -0.66], [0.66, 0.66], [-0.66, 0.66], [-0.66, -0.66]]), poly([[0, -0.36], [0, 0.36]]),
		poly([[-0.36, 0], [0.36, 0]])]

static func slots(n: int, seed_: int) -> Array:
	var icons := ["kette", "muenze", "ziel", "ruecklauf", "schild", "pfeil", "wachsen"]
	var out := []
	for k in 5:
		if k < n:
			out.append({"id": icons[(k + seed_) % icons.size()], "rarity": (k * 2 + seed_) % 5, "firmware": false})
		else:
			out.append({})
	return out

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	cam = Camera3D.new()
	cam.near = 0.1
	cam.far = 3000.0
	root.add_child(cam)
	start_ms = Time.get_ticks_msec()

func _build() -> void:
	# Am Tisch, rechts der Grube.
	field = ExpansionFieldBody.new()
	field.set_sources(glyphs)
	field.position = FIELD_CENTER + Vector3(0, 0.0, 0)
	root.add_child(field)
	var s2 := slots(5, 0)
	s2[2] = {"id": "ruecklauf", "rarity": 4, "firmware": true}
	field.seat([{"id": "rollback", "slots": s2, "armed": true},
		{"id": "overflow", "slots": slots(3, 1), "digits": "-35"}, {"id": "", "slots": []}], true)
	# Bühne abseits: dunkle Platte.
	var floor_mesh := MeshInstance3D.new()
	var plane := BoxMesh.new()
	plane.size = Vector3(160, 0.2, 160)
	floor_mesh.mesh = plane
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.016, 0.03, 0.024)
	floor_mesh.material_override = m
	floor_mesh.position = STAGE + Vector3(0, -0.101, 20)
	root.add_child(floor_mesh)
	for i in ExpansionBody.IDS.size():
		var b := ExpansionBody.new()
		b.glyph_source = glyphs
		b.position = STAGE + Vector3((1 - i / 3) * 7.0, 0, (i % 3 - 1) * 7.0)
		root.add_child(b)
		var id: String = ExpansionBody.IDS[i]
		b.seat({"id": id, "slots": slots(5 if i % 2 == 0 else 2, i), "armed": true,
			"digits": "-35" if id == "overflow" else ""}, true)
		bodies.append(b)
	dock_body = ExpansionBody.new()
	dock_body.glyph_source = glyphs
	dock_body.position = STAGE + Vector3(-14.0, 0, -7.0)
	root.add_child(dock_body)
	dock_body.seat({"id": "", "slots": []}, true)
	swap_body = ExpansionBody.new()
	swap_body.glyph_source = glyphs
	swap_body.position = STAGE + Vector3(-14.0, 0, 0.0)
	root.add_child(swap_body)
	swap_body.seat({"id": "shader", "slots": slots(3, 2), "armed": true}, true)
	for k in 6:
		var t := PatchTileBody.new()
		var icons := ["kette", "muenze", "ziel", "ruecklauf", "schild", "pfeil"]
		t.setup({"lines": glyphs(icons[k]), "color": ExpansionBody.RARITY_COLORS[mini(k, 4)] if k < 5 else ExpansionBody.FIRMWARE_COLOR,
			"rarity": mini(k, 4), "firmware": k == 5})
		t.position = STAGE + Vector3(-14.0, 0.03, 6.0 + (k - 2.5) * 2.0)
		root.add_child(t)
		tiles.append(t)
	stage_field = ExpansionFieldBody.new()
	stage_field.set_sources(glyphs)
	stage_field.position = STAGE + Vector3(0, 0, 40.0)
	root.add_child(stage_field)
	stage_field.seat([{"id": "prognose", "slots": slots(5, 3), "armed": true},
		{"id": "hot_swap", "slots": slots(2, 4), "armed": true}, {"id": "recursion", "slots": slots(4, 5), "alarm": true}], true)

func _look(at: Vector3, from: Vector3, fov := 40.0) -> void:
	cam.fov = fov
	cam.look_at_from_position(from, at, Vector3(1, 0, 0))
	cam.current = true

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(OUT + name + ".png")
	print("BILD ", name)

## Blick wie aus der Gruben-Station: schräg von vorn-links.
func _near(at: Vector3, dist := 7.0) -> void:
	cam.fov = 40.0
	cam.look_at_from_position(at + Vector3(-6.0, 6.6, -1.7).normalized() * dist, at + Vector3(0, 0.6, 0), Vector3.UP)
	cam.current = true

var pending := ""

## Ein Schritt stellt ein, der nächste knipst: das Bild hinkt der Kamera um ein Bild nach.
func _then(name: String, frames := 6) -> void:
	pending = name
	wait = 40 - frames

func _process(_delta: float) -> bool:
	var ms := Time.get_ticks_msec() - start_ms
	if not started:
		if ms > 2500:
			started = true
			game.call("_on_title_new_game")
		return false
	if ms < 9000:
		return false
	wait += 1
	if wait < 40:
		return false
	wait = 0
	if pending != "":
		_shot(pending)
		pending = ""
	var rig: CameraRig = game.get("camera_rig")
	match step:
		0:
			_build()
			var mi := bodies[0].find_child("Korpus", true, false) as MeshInstance3D
			var arr := mi.mesh.surface_get_arrays(0)
			var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
			var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
			var seen := {}
			for k in cols.size():
				var key := "%.3f %.3f %.3f | %.3f" % [cols[k].r, cols[k].g, cols[k].b, uvs[k].x]
				seen[key] = true
			print("FARBEN ", seen.keys())
			rig.zoom_to(CameraRig.Mode.PIT, 0.01)
		1:
			rig.current = true
			_then("01_grube_kamera", 0)
		2:
			print("PIT-KAMERA ", rig.global_position, " fov ", rig.fov, " keep ", rig.keep_aspect)
			var size := Vector2(root.size)
			for i in 3:
				print("  Wabe %d -> %s, Name -> %s" % [i, rig.unproject_position(field.place_world(i)) / size,
					rig.unproject_position(field.to_global(ExpansionFieldBody.LABEL_AT[i])) / size])
			for c in [Vector3(7.6, 0, -5.175), Vector3(7.6, 0, 5.175), Vector3(-7.6, 0, -5.175), Vector3(-7.6, 0, 5.175)]:
				print("  Ecke %s -> %s" % [c, rig.unproject_position(field.to_global(c)) / size])
			_look(FIELD_CENTER, FIELD_CENTER + Vector3(-9.0, 16.0, -4.0), 45.0)
			_then("02_feld_schraeg")
		3:
			_look(FIELD_CENTER, FIELD_CENTER + Vector3(-0.01, 26.0, 0), 40.0)
			_then("03_feld_oben")
		4:
			_look(STAGE, STAGE + Vector3(-12.0, 22.0, -6.0), 50.0)
			_then("04_alle_neun")
		5, 6, 7, 8, 9, 10, 11, 12, 13:
			var i := step - 5
			_near(bodies[i].global_position, 7.0)
			_then("1%d_%s" % [i, ExpansionBody.IDS[i]])
		14:
			_near(dock_body.global_position, 9.5)
			_then("20_deckel")
		15:
			dock_body.seat({"id": "backup", "slots": slots(2, 1), "armed": true})
			_then("21_oeffnet", 22)
		16:
			_then("22_steigt", 26)
		17:
			_then("23_dockt", 28)
		18:
			_then("24_offen", 0)
		19:
			_near(swap_body.global_position, 9.5)
			_then("25_vor_tausch")
		20:
			swap_body.seat({"id": "shader", "slots": [{"id": "kette", "rarity": 3}, {}, {"id": "ziel", "rarity": 1}, {}, {}],
				"armed": true})
			_then("26_tausch_klappt_hoch", 14)
		21:
			_then("27_tausch_bricht", 16)
		22:
			_then("28_tausch_dockt", 20)
		23:
			_then("29_tausch_fertig", 0)
		24:
			_near(bodies[0].global_position, 9.0)
			bodies[0].flash()
			bodies[0].flash(1)
			_then("30_blitz", 8)
		25:
			_look(tiles[2].global_position, tiles[2].global_position + Vector3(-5.0, 6.0, -1.0), 50.0)
			_then("31_kacheln_liegend")
		26:
			rig.zoom_to(CameraRig.Mode.SIDE_BETS, 0.01)
		27:
			rig.current = true
			_then("33_station_wetten", 0)
		28:
			var size := Vector2(root.size)
			for i in 3:
				var lab := field.name_label(i)
				var a := rig.unproject_position(lab.global_position + Vector3(0.33, 0, 0))
				var b := rig.unproject_position(lab.global_position - Vector3(0.33, 0, 0))
				print("  Name %d Höhe %.1f px, Wabe bei %s" % [i, a.distance_to(b), rig.unproject_position(field.place_world(i)) / size])
			_look(stage_field.global_position, stage_field.global_position + Vector3(-12.0, 15.0, -5.0), 50.0)
			_then("32_feld_voll")
		29:
			print("ZEICHENAUFRUFE Feld ", stage_field.draw_calls(), " Wabe voll ", bodies[0].draw_calls(),
				" Deckel ", field.places[2].draw_calls(), " Kachel ", tiles[0].draw_calls())
			quit()
	step += 1
	return false
