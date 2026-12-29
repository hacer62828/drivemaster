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
	if not car.contact_monitor or car.max_contacts_reported < 1:
		_fail("BMW does not report physics contact manifolds.")
		return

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
	if bounds.size.y < 0.08 or bounds.size.y > 1.8:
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

	if not car.get_meta("bmw_interior_added", false) or car.find_child("BMWInterior", true, false) == null:
		_fail("The BMW cockpit interior was not added.")
		return
	var steering_wheel := car.find_child("SteeringWheel", true, false) as MeshInstance3D
	if steering_wheel == null or steering_wheel.position.x >= 0.0 or steering_wheel.position.z >= 0.0:
		_fail("The left-hand-drive steering wheel is not in the forward-left cockpit position.")
		return
	if absf(steering_wheel.rotation.x) > 0.05:
		_fail("The steering wheel is lying flat instead of facing the driver.")
		return
	if int(car.get_meta("bmw_transparent_glass_surfaces", 0)) < 5:
		_fail("The actual BMW window surfaces were not converted to transparent glass.")
		return


	# Verify Car 2 uses the separately hosted BMW M4 GT3 asset and its real meshes.
	var gt3_car := host.call(
		"_make_car",
		"BMW_M4_GT3_Runtime_Verification",
		Color(0.82, 0.84, 0.88),
		Vector3(12.0, 0.0, 0.0),
		false,
		1
	) as RigidBody3D
	if gt3_car == null:
		_fail("DriveMaster's car factory did not create Car 2.")
		return
	gt3_car.freeze = true
	if not gt3_car.has_meta("gt3_model") or not gt3_car.get_meta("gt3_model"):
		_fail("Car 2 did not load the BMW M4 GT3 GLB.")
		return
	var gt3_model := gt3_car.get_meta("custom_model") as Node3D
	if gt3_model == null or not is_instance_valid(gt3_model):
		_fail("BMW M4 GT3 visual was not attached to Car 2.")
		return
	var gt3_mesh_count := 0
	var gt3_surface_count := 0
	var gt3_visible_mesh_count := 0
	var gt3_bounds := AABB()
	var gt3_has_bounds := false
	var gt3_inverse_car := gt3_car.global_transform.affine_inverse()
	var gt3_stack: Array[Node] = [gt3_model]
	while not gt3_stack.is_empty():
		var gt3_node: Node = gt3_stack.pop_back()
		for child in gt3_node.get_children():
			gt3_stack.append(child)
		if not (gt3_node is MeshInstance3D):
			continue
		var gt3_mesh := gt3_node as MeshInstance3D
		if gt3_mesh.mesh == null:
			continue
		gt3_mesh_count += 1
		gt3_surface_count += gt3_mesh.mesh.get_surface_count()
		if gt3_mesh.is_visible_in_tree():
			gt3_visible_mesh_count += 1
		var local_bounds := gt3_mesh.mesh.get_aabb()
		var to_car := gt3_inverse_car * gt3_mesh.global_transform
		for x in [local_bounds.position.x, local_bounds.end.x]:
			for y in [local_bounds.position.y, local_bounds.end.y]:
				for z in [local_bounds.position.z, local_bounds.end.z]:
					var point := to_car * Vector3(x, y, z)
					if not gt3_has_bounds:
						gt3_bounds = AABB(point, Vector3.ZERO)
						gt3_has_bounds = true
					else:
						gt3_bounds = gt3_bounds.expand(point)
	if gt3_mesh_count < 1 or gt3_surface_count < 1 or gt3_visible_mesh_count < 1 or not gt3_has_bounds:
		_fail("BMW M4 GT3 contains no visible renderable mesh surfaces.")
		return
	if gt3_bounds.size.x > 2.5 or gt3_bounds.size.z > 5.2 or gt3_bounds.size.y < 0.08 or gt3_bounds.size.y > 1.8:
		_fail("BMW M4 GT3 fitted dimensions are implausible: " + str(gt3_bounds.size))
		return
	var gt3_fallback_body := gt3_car.get_meta("body_mesh") as MeshInstance3D
	if gt3_fallback_body == null or gt3_fallback_body.visible:
		_fail("Car 2's procedural fallback shell was not hidden under the imported model.")
		return
	if not gt3_car.get_meta("custom_wheels_disabled", false):
		_fail("Car 2's duplicate procedural wheels were not disabled.")
		return
	if int(gt3_car.get_meta("gt3_transparent_glass_surfaces", 0)) < 1:
		_fail("BMW M4 GT3 window material was not detected.")
		return
	if not gt3_car.contact_monitor or gt3_car.max_contacts_reported < 1:
		_fail("BMW M4 GT3 is not configured to report physics contact manifolds.")
		return
	if gt3_car.has_meta("structure_nodes") or gt3_car.has_meta("bmw_structure_from_model"):
		_fail("Legacy GDScript damage structures must not be generated.")
		return
	print("BMW M4 GT3 RUNTIME VERIFICATION PASSED: mesh_instances=", gt3_mesh_count, " surfaces=", gt3_surface_count, " visible_meshes=", gt3_visible_mesh_count, " fitted_bounds=", gt3_bounds.size, " transparent_glass_surfaces=", gt3_car.get_meta("gt3_transparent_glass_surfaces"), " contact_monitor=true max_contacts=", gt3_car.max_contacts_reported, " legacy_damage=removed")

	var visual_root := car.get_node_or_null("VehicleVisualRoot") as Node3D
	if visual_root == null or not is_equal_approx(visual_root.scale.x, 1.0):
		_fail("BMW visuals were not placed under the full-size vehicle scale root.")
		return
	var gt3_visual_root := gt3_car.get_node_or_null("VehicleVisualRoot") as Node3D
	if gt3_visual_root == null or not is_equal_approx(gt3_visual_root.scale.x, 1.0):
		_fail("BMW M4 GT3 visuals were not placed under the full-size vehicle scale root.")
		return

	# Exercise the visible three-mode camera selector and height controls.
	host.call("_build_ui")
	var camera_panel := host.get("cockpit_height_panel") as PanelContainer
	if camera_panel == null or not camera_panel.visible:
		_fail("Always-visible camera view panel was not created.")
		return
	var mode_buttons: Array = host.get("camera_mode_buttons")
	if mode_buttons.size() != 3:
		_fail("Camera selector does not expose CHASE, HOOD and COCKPIT.")
		return
	host.call("_set_camera_view_mode", 1)
	if int(host.get("camera_view_mode")) != 1 or bool(host.get("cockpit_view")):
		_fail("Hood camera mode did not activate correctly.")
		return
	host.call("_set_camera_view_mode", 2)
	if int(host.get("camera_view_mode")) != 2 or not bool(host.get("cockpit_view")):
		_fail("Cockpit camera mode did not activate correctly.")
		return
	host.call("_set_camera_view_mode", 0)
	host.call("_toggle_camera_view")
	if int(host.get("camera_view_mode")) != 1:
		_fail("Quick camera-view button did not cycle to the next mode.")
		return
	var initial_camera_height := float(host.get("cockpit_camera_height"))
	host.call("_adjust_cockpit_camera_height", 0.05)
	if float(host.get("cockpit_camera_height")) <= initial_camera_height:
		_fail("Cockpit camera height controls did not change the view height.")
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
