extends SceneTree

func _initialize() -> void:
	call_deferred("_verify_bmw")


func _fail(message: String) -> void:
	push_error("BMW RUNTIME VERIFICATION FAILED: " + message)
	quit(1)


func _verify_bmw() -> void:
	var main_script := load("res://scripts/main.gd")
	if main_script == null:
		_fail("Could not load DriveMaster's main script.")
		return

	var host := Node3D.new()
	host.set_script(main_script)
	get_root().add_child(host)
	await process_frame

	# Use the same car factory used by the garage and gameplay. This exercises
	# the actual GLB load, fit, geometry check, and procedural-body fallback.
	var car := host.call(
		"_make_car",
		"BMW_Runtime_Verification",
		Color(0.12, 0.16, 0.22),
		Vector3.ZERO,
		false,
		0
	) as RigidBody3D
	if car == null:
		_fail("DriveMaster's car factory did not return a RigidBody3D.")
		return
	car.freeze = true

	if not car.has_meta("custom_model"):
		_fail("The custom GLB was rejected; DriveMaster kept its fallback body.")
		return

	var model := car.get_meta("custom_model") as Node3D
	if model == null or not is_instance_valid(model):
		_fail("The custom BMW visual was not attached to the car.")
		return

	var source_front_axis := model.global_transform.basis.z.normalized()
	if source_front_axis.dot(Vector3.FORWARD) < 0.98:
		_fail("The imported BMW nose is not aligned with DriveMaster forward (-Z).")
		return
	if int(car.get_meta("bmw_hidden_wipers", 0)) < 1:
		_fail("The separate BMW wiper obstruction was not hidden.")
		return
	var wiper_node := model.find_child("wiper", true, false)
	if wiper_node != null and wiper_node is Node3D and (wiper_node as Node3D).visible:
		_fail("The BMW wiper obstruction is still visible.")
		return

	var mesh_count := 0
	var visible_mesh_count := 0
	var hidden_mesh_names: Array[String] = []
	var surface_count := 0
	var bounds := AABB()
	var has_bounds := false
	var inverse_car := car.global_transform.affine_inverse()
	var stack: Array[Node] = [model]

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
			visible_mesh_count += 1
		else:
			hidden_mesh_names.append(str(mesh_node.get_path()))
		var mesh_bounds := mesh_node.mesh.get_aabb()
		var to_car := inverse_car * mesh_node.global_transform
		for x in [mesh_bounds.position.x, mesh_bounds.end.x]:
			for y in [mesh_bounds.position.y, mesh_bounds.end.y]:
				for z in [mesh_bounds.position.z, mesh_bounds.end.z]:
					var point := to_car * Vector3(x, y, z)
					if not has_bounds:
						bounds = AABB(point, Vector3.ZERO)
						has_bounds = true
					else:
						bounds = bounds.expand(point)

	print("BMW hierarchy root class=", model.get_class(), " visible_meshes=", visible_mesh_count, "/", mesh_count)
	if visible_mesh_count < 1:
		_fail("The imported BMW hierarchy contains no visible mesh instances. Hidden nodes: " + str(hidden_mesh_names.slice(0, 12)))
		return
	if mesh_count < 1 or surface_count < 1 or not has_bounds:
		_fail("The imported BMW has no renderable mesh surfaces.")
		return

	# These are the expected fitted chassis proportions. A giant studio floor,
	# detached oversized object, or badly scaled root must fail this test.
	if bounds.size.x > 2.5 or bounds.size.z > 5.2:
		_fail("Fitted model is oversized: " + str(bounds.size))
		return
	if bounds.size.y < 0.30 or bounds.size.y > 2.50:
		_fail("Fitted model has an implausible body height: " + str(bounds.size))
		return

	var procedural_body := car.get_meta("body_mesh") as MeshInstance3D
	if procedural_body == null or procedural_body.visible:
		_fail("The imported visual was not activated over the fallback shell.")
		return

	if not car.get_meta("custom_wheels_disabled", false):
		_fail("The old procedural wheels were not disabled for the custom BMW.")
		return
	for wheel_pivot in car.get_meta("wheel_pivots", []):
		if wheel_pivot is Node3D and wheel_pivot.visible:
			_fail("A blocky procedural wheel is still visible.")
			return

	if not car.get_meta("bmw_interior_added", false) or car.get_node_or_null("BMWInterior") == null:
		_fail("The BMW cockpit interior was not added.")
		return
	var steering_wheel := car.get_node_or_null("BMWInterior/SteeringWheel") as MeshInstance3D
	if steering_wheel == null or steering_wheel.position.x >= 0.0 or steering_wheel.position.z >= 0.0:
		_fail("The left-hand-drive steering wheel is not in the forward-left cockpit position.")
		return
	if absf(steering_wheel.rotation.x) > 0.05:
		_fail("The steering wheel is lying flat instead of facing the driver.")
		return
	if int(car.get_meta("bmw_transparent_glass_surfaces", 0)) < 5:
		_fail("The actual BMW window surfaces were not converted to transparent glass.")
		return

	print(
		"BMW RUNTIME VERIFICATION PASSED: mesh_instances=",
		mesh_count,
		" surfaces=",
		surface_count,
		" visible_meshes=",
		visible_mesh_count,
		" fitted_bounds=",
		bounds.size,
		" transparent_window_surfaces=",
		car.get_meta("bmw_transparent_glass_surfaces"),
		" wipers_hidden=",
		car.get_meta("bmw_hidden_wipers"),
		" front_axis=",
		source_front_axis,
		" interior=true procedural_wheels=hidden"
	)
	quit(0)
