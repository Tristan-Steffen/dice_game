extends GutTest
## Die KARTUSCHE einer Schaltung: eine Größe, Klammern nur dauerhaft, geteilte Meshes.

func _cart(circuit_id: String, permanent: bool) -> CircuitCartBody:
	var cart := CircuitCartBody.new()
	add_child_autofree(cart)
	cart.setup(GameRun.new_run().circuit_view(circuit_id), permanent)
	return cart

func _bounds(node: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for child in node.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		if not mesh.visible:
			continue
		var local := node.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
		box = local if first else box.merge(local)
		first = false
	return box

func test_one_size_for_every_circuit() -> void:
	var a := _bounds(_cart(Circuit.ASH_PAYS, false))
	var b := _bounds(_cart(Circuit.SECOND_PRESS, false))
	assert_almost_eq(a.size.x, b.size.x, 0.001)
	assert_almost_eq(a.size.z, b.size.z, 0.001)
	assert_almost_eq(a.size.x, CircuitCartBody.DEPTH, 0.05)
	assert_almost_eq(a.size.z, CircuitCartBody.WIDTH, 0.05)
	assert_lte(a.end.y, CircuitCartBody.HEIGHT + 0.001)

func test_permanent_carries_clamps_and_solder() -> void:
	var akt := _cart(Circuit.ASH_PAYS, false)
	var perm := _cart(Circuit.ASH_PAYS, true)
	assert_eq(akt.clamp_count(), 0)
	assert_eq(perm.clamp_count(), 2)
	assert_not_null(perm.get_node_or_null("Lot3"))
	assert_null(akt.get_node_or_null("Lot0"))

func test_clamp_opens_and_closes() -> void:
	var cart := _cart(Circuit.ASH_PAYS, true)
	cart.set_clamp(0.0)
	var open := (cart.get_node("Klammer0") as Node3D).position
	cart.set_clamp(1.0)
	assert_gt(open.y, 0.1)
	assert_eq((cart.get_node("Klammer0") as Node3D).position, Vector3.ZERO)

func test_tint_follows_the_kind() -> void:
	var cart := _cart(Circuit.ASH_PAYS, false)
	var want := CircuitCartBody.tint_of(Circuit.by_id(Circuit.ASH_PAYS).kind)
	assert_eq(cart.tint(), want)
	assert_lte(maxf(want.r, maxf(want.g, want.b)), 1.0001)

func test_meshes_are_shared() -> void:
	var a := _cart(Circuit.ASH_PAYS, false)
	var b := _cart(Circuit.SECOND_PRESS, false)
	assert_same((a.get_node("Koerper") as MeshInstance3D).mesh, (b.get_node("Koerper") as MeshInstance3D).mesh)

func test_same_setup_builds_once() -> void:
	var cart := _cart(Circuit.ASH_PAYS, false)
	var body := cart.get_node("Koerper")
	cart.setup(GameRun.new_run().circuit_view(Circuit.ASH_PAYS), false)
	assert_same(cart.get_node("Koerper"), body)

func test_solder_flash_settles() -> void:
	var cart := _cart(Circuit.ASH_PAYS, true)
	cart.flash_solder()
	assert_eq(cart.solder_glow(), CircuitCartBody.SOLDER_FLASH)
	cart.settle_hard()
	assert_eq(cart.solder_glow(), CircuitCartBody.SOLDER)
