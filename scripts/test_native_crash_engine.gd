extends SceneTree

func _initialize() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	if not ClassDB.class_exists("DriveMasterCrashEngine"):
		_fail("DriveMasterCrashEngine GDExtension class did not register.")
		return
	var engine: Object = ClassDB.instantiate("DriveMasterCrashEngine")
	if engine == null or int(engine.call("abi_version")) != 1:
		_fail("Native engine ABI version check failed.")
		return
	if int(engine.call("kernel_version")) != 1:
		_fail("Native engine kernel version check failed.")
		return

	var vertex_values := PackedFloat32Array([
		-2.0, -0.5, -1.0, 2.0, -0.5, -1.0,
		-2.0, 0.5, -1.0, 2.0, 0.5, -1.0,
		-2.0, -0.5, 1.0, 2.0, -0.5, 1.0,
		-2.0, 0.5, 1.0, 2.0, 0.5, 1.0
	])
	var vertex_bytes := PackedByteArray()
	vertex_bytes.resize(vertex_values.size() * 4)
	for index in range(vertex_values.size()):
		vertex_bytes.encode_float(index * 4, vertex_values[index])

	var rig: Dictionary = engine.call("auto_rig_f32", vertex_bytes, 8)
	if int(rig.get("status", -1)) != 0:
		_fail("Native auto-rig failed: " + str(rig.get("error", "unknown error")))
		return
	if int(rig["node_count"]) != 67 or int(rig["beam_count"]) != 192:
		_fail("Native bridge returned incorrect node/beam counts.")
		return
	if rig["nodes"].size() != 67 * 16 or rig["beams"].size() != 192 * 40:
		_fail("Native bridge returned buffers with incorrect sizes.")
		return
	var invalid_wheel_centers := PackedByteArray()
	invalid_wheel_centers.resize(48)
	invalid_wheel_centers.encode_float(0, NAN)
	var invalid_fit: Dictionary = engine.call(
		"fit_wheel_hubs_f32", rig["nodes"], rig["beams"], invalid_wheel_centers
	)
	if int(invalid_fit.get("status", 0)) >= 0:
		_fail("Native wheel fitting accepted a non-finite wheel center.")
		return

	var velocities := PackedByteArray()
	velocities.resize(67 * 12)
	var step: Dictionary = engine.call(
		"step_world_f32",
		rig["nodes"], velocities, 67, rig["beams"], 192,
		PackedByteArray(), 0, 1.0 / 60.0, 4, Vector3(0.0, -9.81, 0.0)
	)
	if int(step.get("status", -1)) != 192:
		_fail("Native fixed-step call failed: " + str(step.get("error", "unknown error")))
		return
	if step["nodes"].size() != 67 * 16 or step["velocities"].size() != 67 * 12:
		_fail("Native fixed-step call returned malformed arrays.")
		return

	# Exercise the same generic Node3D component used by game vehicles.
	var mesh_instance := MeshInstance3D.new()
	var vehicle_mesh := BoxMesh.new()
	vehicle_mesh.size = Vector3(4.0, 1.0, 2.0)
	mesh_instance.mesh = vehicle_mesh
	var vehicle_root := RigidBody3D.new()
	var chassis_collision := CollisionShape3D.new()
	chassis_collision.name = "DriveMasterTestChassisCollision"
	var chassis_box := BoxShape3D.new()
	chassis_box.size = Vector3(4.0, 1.0, 2.0)
	chassis_collision.shape = chassis_box
	vehicle_root.add_child(chassis_collision)
	vehicle_root.set_meta("chassis_collision", chassis_collision)
	vehicle_root.add_child(mesh_instance)

	for wheel_index in range(4):
		var wheel := MeshInstance3D.new()
		wheel.name = [
			"Wheel_Front_Left", "Wheel_Front_Right",
			"Wheel_Rear_Left", "Wheel_Rear_Right"
		][wheel_index]
		var wheel_mesh := CylinderMesh.new()
		wheel_mesh.top_radius = 0.34
		wheel_mesh.bottom_radius = 0.34
		wheel_mesh.height = 0.22
		wheel.mesh = wheel_mesh
		wheel.rotation.z = PI * 0.5
		wheel.position = Vector3(
			-1.0 if wheel_index % 2 == 0 else 1.0,
			-0.2,
			1.5 if wheel_index < 2 else -1.5
		)
		vehicle_root.add_child(wheel)

	var door_part := MeshInstance3D.new()
	door_part.name = "Door_Left"
	var door_mesh := BoxMesh.new()
	door_mesh.size = Vector3(0.18, 0.8, 1.0)
	door_part.mesh = door_mesh
	door_part.position = Vector3(-1.0, 0.6, 0.0)
	vehicle_root.add_child(door_part)

	var glass_part := MeshInstance3D.new()
	glass_part.name = "Windshield_Glass"
	var glass_mesh := BoxMesh.new()
	glass_mesh.size = Vector3(1.2, 0.5, 0.08)
	glass_part.mesh = glass_mesh
	glass_part.position = Vector3(0.0, 1.1, 0.9)
	vehicle_root.add_child(glass_part)

	root.add_child(vehicle_root)

	var simulation_script = load("res://scripts/vehicle_crash_simulation.gd")
	var simulation := simulation_script.new() as Node3D
	root.add_child(simulation)
	var initialized: Dictionary = simulation.initialize_for_vehicle(vehicle_root)
	if not initialized.get("ok", false):
		_fail("Reusable vehicle crash component failed: " + str(initialized.get("error", "unknown error")))
		return
	if int(initialized["node_count"]) != 73 or int(initialized["beam_count"]) != 198:
		_fail("Reusable component did not initialize four wheels, a door and glass as six separately attached parts.")
		return
	var initial_state: Dictionary = simulation.get_simulation_state()
	if int(initial_state.get("deformable_part_count", 0)) != 6 or int(initial_state.get("wheel_count", 0)) != 4:
		_fail("Four wheel meshes, the door and glass were not given independent NexLang attachment beams.")
		return
	var part_bindings: Array = simulation._geometry["deformable_part_bindings"]
	var vertex_map: PackedByteArray = simulation._buffers["vertex_map"]
	for binding in part_bindings:
		var expected_anchor := int(binding["attachment_node_index"])
		for surface in binding["surfaces"]:
			var first_vertex := int(surface["vertex_start"])
			var part_vertex_count := (surface["original_vertices"] as PackedVector3Array).size()
			for local_vertex_index in range(part_vertex_count):
				var map_offset := (first_vertex + local_vertex_index) * 32
				if int(vertex_map.decode_u32(map_offset)) != expected_anchor or not is_equal_approx(vertex_map.decode_float(map_offset + 16), 1.0):
					_fail("A detachable part vertex was not bound to its own NexLang structural anchor.")
					return
	var anchored_binding: Dictionary = part_bindings[0]
	var anchored_surface: Dictionary = anchored_binding["surfaces"][0]
	var anchored_instance: MeshInstance3D = anchored_binding["instance"]
	var anchored_node := int(anchored_binding["attachment_node_index"])
	var root_from_mesh: Transform3D = anchored_surface["root_from_mesh"]
	var original_part_vertex: Vector3 = anchored_surface["original_vertices"][0]
	var original_root_vertex := root_from_mesh * original_part_vertex
	var simulated_nodes: PackedByteArray = simulation._buffers["nodes"]
	var anchor_offset := anchored_node * 16
	simulated_nodes.encode_float(anchor_offset, simulated_nodes.decode_float(anchor_offset) + 0.2)
	simulation._buffers["nodes"] = simulated_nodes
	if not simulation._importer.apply_deformation(simulation._geometry, simulation._buffers):
		_fail("The importer rejected an appended NexLang part-anchor node.")
		return
	var moved_arrays: Array = (anchored_instance.mesh as ArrayMesh).surface_get_arrays(0)
	var moved_vertices: PackedVector3Array = moved_arrays[Mesh.ARRAY_VERTEX]
	var moved_root_vertex := root_from_mesh * moved_vertices[0]
	var expected_part_delta: Vector3 = simulation._from_canonical(
		Vector3(0.2, 0.0, 0.0), simulation._geometry["canonical_axes"]
	)
	if moved_root_vertex.distance_to(original_root_vertex + expected_part_delta) > 0.001:
		_fail("A detachable mesh did not follow its own NexLang anchor displacement.")
		return
	simulation._buffers["nodes"] = simulation._buffers["rest_nodes"].duplicate()
	if not simulation._importer.apply_deformation(simulation._geometry, simulation._buffers):
		_fail("The vehicle part mesh could not restore after the anchor test.")
		return
	var first_hull_segment := vehicle_root.get_node("DriveMasterDeformableHullSegment_0") as CollisionShape3D
	var hull_shape := first_hull_segment.shape as BoxShape3D
	var original_hull_size_length := hull_shape.size.length()
	var collision_test_nodes: PackedByteArray = simulation._buffers["nodes"].duplicate()
	for station in range(2):
		for vertical in range(3):
			var lattice_node := station * 9 + vertical
			var node_offset := lattice_node * 16
			collision_test_nodes.encode_float(
				node_offset, collision_test_nodes.decode_float(node_offset) + 0.3
			)
	simulation._buffers["nodes"] = collision_test_nodes
	simulation._sync_chassis_collision()
	if hull_shape.size.length() >= original_hull_size_length - 0.05:
		_fail("The segmented collision hull did not follow structural node deformation.")
		return
	simulation._buffers["nodes"] = simulation._buffers["rest_nodes"].duplicate()
	simulation._sync_chassis_collision()
	if not (chassis_collision.shape is BoxShape3D):
		_fail("Vehicle chassis collision proxy was not preserved as a box shape.")
		return
	if not chassis_collision.disabled:
		_fail("The old single chassis box was not disabled after segmented hull setup.")
		return
	for segment_index in range(6):
		var hull_segment := vehicle_root.get_node_or_null(
			"DriveMasterDeformableHullSegment_%d" % segment_index
		)
		if not (hull_segment is CollisionShape3D) or not ((hull_segment as CollisionShape3D).shape is BoxShape3D):
			_fail("Deforming chassis hull segment %d was not created." % segment_index)
			return
		if (hull_segment as CollisionShape3D).disabled:
			_fail("Deforming chassis hull segment %d is disabled." % segment_index)
			return
	for wheel_index in range(4):
		var wheel_contact := vehicle_root.get_node_or_null("DriveMasterWheelContact_%d" % wheel_index)
		if not (wheel_contact is CollisionShape3D) or not ((wheel_contact as CollisionShape3D).shape is SphereShape3D):
			_fail("Detected wheel %d did not receive an independent contact proxy." % wheel_index)
			return
		if (wheel_contact as CollisionShape3D).shape.radius <= 0.1:
			_fail("Detected wheel %d received an invalid contact radius." % wheel_index)
			return
	var initial_hull_size := (chassis_collision.shape as BoxShape3D).size
	if initial_hull_size.x <= 0.1 or initial_hull_size.y <= 0.1 or initial_hull_size.z <= 0.1:
		_fail("Adaptive chassis collision bounds are invalid: %s" % str(initial_hull_size))
		return
	if not simulation.submit_contact(Vector3.ZERO, Vector3.UP, Vector3.DOWN * 5.0, 5.0, 2.0):
		_fail("Reusable component rejected a valid test contact.")
		return
	if not simulation.submit_contact(Vector3(0.01, 0.0, 0.0), Vector3.UP, Vector3.DOWN * 4.0, 3.0, 2.0):
		_fail("Reusable component rejected a near-duplicate contact.")
		return
	var before_step_state: Dictionary = simulation.get_simulation_state()
	if int(before_step_state["pending_contact_count"]) != 1 or int(before_step_state["deduplicated_contact_count"]) != 1:
		_fail("Nearby contacts were not deduplicated before the NexLang step.")
		return
	simulation._physics_process(1.0 / 60.0)
	var simulation_state: Dictionary = simulation.get_simulation_state()
	if int(simulation_state["pending_contact_count"]) != 0:
		_fail("Reusable component did not consume its fixed-step contact buffer.")
		return
	var detected_wheels: Array = simulation._geometry["wheel_bindings"]
	detected_wheels[0]["detached"] = true
	simulation._sync_wheel_contact_shapes()
	if not (vehicle_root.get_node("DriveMasterWheelContact_0") as CollisionShape3D).disabled:
		_fail("A detached wheel kept its chassis contact proxy active.")
		return
	detected_wheels[0]["detached"] = false
	simulation._sync_wheel_contact_shapes()
	if (vehicle_root.get_node("DriveMasterWheelContact_0") as CollisionShape3D).disabled:
		_fail("A restored wheel did not reactivate its contact proxy.")
		return

	print("DriveMaster GDExtension loaded and registered: passed")
	print("NexLang auto-rig reached through Godot: passed")
	print("NexLang fixed-step world reached through Godot: passed")
	print("Adaptive chassis collision bounds initialized from structure: passed")
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
