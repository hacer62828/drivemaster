extends SceneTree

func _initialize() -> void:
	call_deferred("_verify_ssc")

func _fail(message: String) -> void:
	push_error("SSC ULTIMATE AERO VERIFICATION FAILED: " + message)
	quit(1)

func _get_mesh_stats(model_root: Node3D, relative_to: Node3D) -> Dictionary:
	var mesh_count := 0
	var visible_count := 0
	var surface_count := 0
	var bounds := AABB()
	var has_bounds := false
	var inverse_root := relative_to.global_transform.affine_inverse()
	var stack: Array[Node] = [model_root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child in node.get_children():
			stack.append(child)
		if not (node is MeshInstance3D):
			continue
		var mesh_node := node as MeshInstance3D
		if mesh_node.mesh == null:
			continue
		mesh_count += 1
		surface_count += mesh_node.mesh.get_surface_count()
		if mesh_node.is_visible_in_tree():
			visible_count += 1
		var mesh_bounds := mesh_node.mesh.get_aabb()
		var to_root := inverse_root * mesh_node.global_transform
		for x in [mesh_bounds.position.x, mesh_bounds.end.x]:
			for y in [mesh_bounds.position.y, mesh_bounds.end.y]:
				for z in [mesh_bounds.position.z, mesh_bounds.end.z]:
					var point := to_root * Vector3(x, y, z)
					if not has_bounds:
						bounds = AABB(point, Vector3.ZERO)
						has_bounds = true
					else:
						bounds = bounds.expand(point)
	return {
		"mesh_count": mesh_count,
		"visible_count": visible_count,
		"surface_count": surface_count,
		"bounds": bounds,
		"has_bounds": has_bounds
	}

func _verify_ssc() -> void:
	var main_script := load("res://scripts/main.gd")
	if main_script == null:
		_fail("Could not load DriveMaster's main script.")
		return
	var host := Node3D.new()
	host.set_script(main_script)
	get_root().add_child(host)
	await process_frame

	var car := host.call(
		"_make_car",
		"SSC_Ultimate_Aero_Runtime_Verification",
		Color(0.66, 0.69, 0.73),
		Vector3.ZERO,
		false,
		2
	) as RigidBody3D
	if car == null:
		_fail("DriveMaster's car factory did not return a RigidBody3D for Car 3.")
		return
	car.freeze = true
	if not car.get_meta("ssc_model", false):
		_fail("Car 3 did not load the SSC Ultimate Aero TT GLB.")
		return
	var model := car.get_meta("custom_model") as Node3D
	if model == null or not is_instance_valid(model):
		_fail("The SSC visual was not attached to the vehicle.")
		return
	var stats := _get_mesh_stats(model, car)
	if int(stats.mesh_count) < 40 or int(stats.visible_count) < 20 or int(stats.surface_count) < 10 or not stats.has_bounds:
		_fail("SSC has insufficient visible mesh geometry: " + str(stats))
		return
	var bounds: AABB = stats.bounds
	if bounds.size.x > 2.5 or bounds.size.z > 5.2 or bounds.size.y < 0.08 or bounds.size.y > 1.8:
		_fail("SSC fitted dimensions are implausible: " + str(bounds.size))
		return
	var fallback_body := car.get_meta("body_mesh") as MeshInstance3D
	if fallback_body == null or fallback_body.visible:
		_fail("The procedural fallback shell was not hidden under the imported SSC.")
		return
	if not car.get_meta("custom_wheels_disabled", false):
		_fail("The old procedural wheels were not disabled for the imported SSC.")
		return
	if not car.contact_monitor or car.max_contacts_reported < 1:
		_fail("SSC is not configured to report physics contact manifolds.")
		return
	if car.has_meta("structure_nodes") or car.has_meta("bmw_structure_from_model"):
		_fail("Legacy GDScript damage structures must not be generated for SSC.")
		return
	var visual_root := car.get_node_or_null("VehicleVisualRoot") as Node3D
	if visual_root == null or not is_equal_approx(visual_root.scale.x, 1.0):
		_fail("SSC visuals were not placed under the full-size vehicle scale root.")
		return
	print("SSC ULTIMATE AERO RUNTIME VERIFIED: meshes=", stats.mesh_count, " visible=", stats.visible_count, " surfaces=", stats.surface_count, " bounds=", bounds.size, " contact_monitor=true max_contacts=", car.max_contacts_reported, " legacy_damage=removed")

	var preview_parent := Node3D.new()
	host.add_child(preview_parent)
	var preview := host.call(
		"_make_car",
		"SSC_Garage_Preview_Verification",
		Color(0.66, 0.69, 0.73),
		Vector3(10.0, 0.0, 0.0),
		false,
		2,
		preview_parent
	) as RigidBody3D
	if preview == null:
		_fail("Garage preview car could not be created.")
		return
	var preview_model := preview.find_child("GaragePreviewModel", true, false) as Node3D
	if preview_model == null:
		_fail("The SSC asset was not selected by the garage preview path.")
		return
	var preview_stats := _get_mesh_stats(preview_model, preview)
	if int(preview_stats.visible_count) < 20:
		_fail("Garage preview contains too few visible SSC meshes: " + str(preview_stats))
		return
	print("SSC GARAGE PREVIEW VERIFIED: visible_meshes=", preview_stats.visible_count, " surfaces=", preview_stats.surface_count)
	quit(0)
