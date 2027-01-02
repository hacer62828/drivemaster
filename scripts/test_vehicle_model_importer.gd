extends SceneTree

const Importer = preload("res://scripts/vehicle_model_importer.gd")
const CUBE_PATH := "res://tests/assets/vehicle_import_cube.obj"

func _initialize() -> void:
	var importer = Importer.new()
	var result: Dictionary = importer.load_vehicle_model(CUBE_PATH)
	if not result.get("ok", false):
		_fail("OBJ import failed: " + str(result.get("error", "unknown error")))
		return

	var root: Node3D = result["root"]
	var geometry: Dictionary = importer.collect_vehicle_geometry(root)
	if not geometry.get("ok", false):
		_fail("Geometry extraction failed: " + str(geometry.get("error", "unknown error")))
		return
	if int(geometry["vertex_count"]) != 36:
		_fail("Expected 36 triangulated face vertices, got %d." % int(geometry["vertex_count"]))
		return
	if geometry["vertex_bytes"].size() != int(geometry["vertex_count"]) * 12:
		_fail("Packed vertex buffer has the wrong byte length.")
		return
	if geometry["canonical_axes"] != PackedInt32Array([2, 1, 0]):
		_fail("The importer did not infer the long-X, short-Y, width-Z vehicle axes.")

	var buffers: Dictionary = importer.create_auto_rig_buffers(geometry)
	if not buffers.get("ok", false):
		_fail("Auto-rig buffers were not created.")
		return
	if buffers["nodes"].size() != 67 * 16 or buffers["beams"].size() != 192 * 40:
		_fail("Auto-rig node or beam buffer capacity is incorrect.")

	# Simulate one native-engine output: every vertex is influenced by node 0.
	# This checks the mesh deformation mapping independently of native physics.
	importer.capture_rest_nodes(buffers)
	var nodes: PackedByteArray = buffers["nodes"]
	var rest_nodes: PackedByteArray = buffers["rest_nodes"]
	nodes.encode_float(0, 1.0)
	rest_nodes.encode_float(0, 0.0)
	var vertex_map: PackedByteArray = buffers["vertex_map"]
	for vertex_index in range(int(geometry["vertex_count"])):
		var offset := vertex_index * 32
		vertex_map.encode_u32(offset, 0)
		vertex_map.encode_u32(offset + 4, 0)
		vertex_map.encode_u32(offset + 8, 0)
		vertex_map.encode_u32(offset + 12, 0)
		vertex_map.encode_float(offset + 16, 1.0)
		vertex_map.encode_float(offset + 20, 0.0)
		vertex_map.encode_float(offset + 24, 0.0)
		vertex_map.encode_float(offset + 28, 0.0)

	if not importer.apply_deformation(geometry, buffers):
		_fail("Mesh deformation application returned false.")
		return
	var bindings: Array = geometry["mesh_bindings"]
	if bindings.is_empty():
		_fail("No MeshInstance3D surface binding was collected.")
		return
	var instance: MeshInstance3D = bindings[0]["instance"]
	var deformed_arrays: Array = instance.mesh.surface_get_arrays(0)
	var deformed_vertices: PackedVector3Array = deformed_arrays[Mesh.ARRAY_VERTEX]
	if deformed_vertices.is_empty() or not is_equal_approx(deformed_vertices[0].z, 0.0):
		_fail("Weighted canonical-axis displacement was not mapped back to the original mesh axis.")
		return
	var deformed_normals: PackedVector3Array = deformed_arrays[Mesh.ARRAY_NORMAL]
	if deformed_normals.size() != deformed_vertices.size() or deformed_normals[0].length_squared() < 0.5:
		_fail("Triangle normals were not rebuilt after deformation.")
		return

	# Verify additional interchange formats use the same normalized mesh pipeline.
	for format_case in [
		{"path": "res://tests/assets/vehicle_import_cube.stl", "name": "STL"},
		{"path": "res://tests/assets/vehicle_import_cube.ply", "name": "PLY"}
	]:
		var additional_result: Dictionary = importer.load_vehicle_model(format_case["path"])
		if not additional_result.get("ok", false):
			_fail("%s import failed: %s" % [format_case["name"], additional_result.get("error", "unknown error")])
			return
		var additional_root: Node3D = additional_result["root"]
		var additional_geometry: Dictionary = importer.collect_vehicle_geometry(additional_root)
		if not additional_geometry.get("ok", false) or int(additional_geometry.get("vertex_count", 0)) != 36:
			_fail("%s geometry was not normalized to 36 triangle vertices." % format_case["name"])
			return
		additional_root.free()

	# Generate temporary binary little-endian STL and PLY fixtures, then pass
	# them through the exact same public importer entry point.
	var binary_stl_path := "user://drivemaster_binary_fixture.stl"
	if not _write_binary_stl(binary_stl_path):
		_fail("Could not create the binary STL test fixture.")
		return
	var binary_stl_result: Dictionary = importer.load_vehicle_model(binary_stl_path)
	if not binary_stl_result.get("ok", false):
		_fail("Binary STL import failed: " + str(binary_stl_result.get("error", "unknown error")))
		return
	var binary_stl_geometry: Dictionary = importer.collect_vehicle_geometry(binary_stl_result["root"])
	if not binary_stl_geometry.get("ok", false) or int(binary_stl_geometry.get("vertex_count", 0)) != 6:
		_fail("Binary STL did not produce its expected triangle vertex cloud.")
		return
	binary_stl_result["root"].free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(binary_stl_path))

	var binary_ply_path := "user://drivemaster_binary_fixture.ply"
	if not _write_binary_ply(binary_ply_path):
		_fail("Could not create the binary PLY test fixture.")
		return
	var binary_ply_result: Dictionary = importer.load_vehicle_model(binary_ply_path)
	if not binary_ply_result.get("ok", false):
		_fail("Binary PLY import failed: " + str(binary_ply_result.get("error", "unknown error")))
		return
	var binary_ply_geometry: Dictionary = importer.collect_vehicle_geometry(binary_ply_result["root"])
	if not binary_ply_geometry.get("ok", false) or int(binary_ply_geometry.get("vertex_count", 0)) != 6:
		_fail("Binary PLY did not produce its expected triangle vertex cloud.")
		return
	binary_ply_result["root"].free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(binary_ply_path))

	var supported := importer.get_supported_formats()
	if not supported.has("glb") or not supported.has("obj") or not supported.has("stl") or not supported.has("ply"):
		_fail("The importer format registry is incomplete.")
		return

	# Separate mesh objects are classified as wheels, doors and glass without
	# a per-vehicle definition file.
	var parts_body := RigidBody3D.new()
	parts_body.name = "PartsClassificationTestBody"
	root.add_child(parts_body)
	var parts_root := Node3D.new()
	parts_body.add_child(parts_root)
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
			0.2,
			1.5 if wheel_index < 2 else -1.5
		)
		parts_root.add_child(wheel)

	var door := MeshInstance3D.new()
	door.name = "Door_Left"
	var door_mesh := BoxMesh.new()
	door_mesh.size = Vector3(0.18, 0.8, 1.0)
	door.mesh = door_mesh
	door.position = Vector3(-1.0, 0.75, 0.0)
	parts_root.add_child(door)

	var glass := MeshInstance3D.new()
	glass.name = "Windshield_Glass"
	var glass_mesh := BoxMesh.new()
	glass_mesh.size = Vector3(1.3, 0.5, 0.08)
	glass.mesh = glass_mesh
	glass.position = Vector3(0.0, 1.2, 0.9)
	parts_root.add_child(glass)

	var parts_geometry: Dictionary = importer.collect_vehicle_geometry(parts_body)
	if not parts_geometry.get("ok", false):
		_fail("Separate vehicle part geometry failed to collect.")
		return
	# A single OBJ file can contain named objects/material tags for separate
	# wheels, doors and glass; those groups must survive import normalization.
	var multi_obj_path := "user://drivemaster_named_parts.obj"
	if not _write_multi_object_obj(multi_obj_path):
		_fail("Could not create the multi-object OBJ fixture.")
		return
	var multi_obj_result: Dictionary = importer.load_vehicle_model(multi_obj_path)
	if not multi_obj_result.get("ok", false):
		_fail("Multi-object OBJ import failed: " + str(multi_obj_result.get("error", "unknown error")))
		return
	var multi_obj_root: Node3D = multi_obj_result["root"]
	if multi_obj_root.get_child_count() != 1:
		_fail("OBJ import wrapper did not contain exactly one scene root.")
		return
	var multi_obj_scene: Node3D = multi_obj_root.get_child(0) as Node3D
	if multi_obj_scene == null or multi_obj_scene.get_child_count() != 7:
		_fail("Named OBJ groups were flattened instead of preserved as seven separate meshes; children=%d." % (
			-1 if multi_obj_scene == null else multi_obj_scene.get_child_count()
		))
		return
	var multi_obj_geometry: Dictionary = importer.collect_vehicle_geometry(multi_obj_root)
	if not multi_obj_geometry.get("ok", false):
		_fail("Multi-object OBJ geometry collection failed.")
		return
	var multi_obj_counts: Dictionary = multi_obj_geometry["part_counts"]
	if int(multi_obj_counts.get("wheel", 0)) != 4 or int(multi_obj_counts.get("door", 0)) != 1 or int(multi_obj_counts.get("glass", 0)) != 1:
		_fail("Multi-object OBJ names/materials did not classify parts correctly: %s" % str(multi_obj_counts))
		return
	if int(multi_obj_geometry["deformable_part_count"]) != 6:
		_fail("Multi-object OBJ did not generate six part attachment descriptors.")
		return
	multi_obj_root.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(multi_obj_path))

	var material_obj_path := "user://drivemaster_material_test.obj"
	var material_mtl_path := "user://drivemaster_material_test.mtl"
	var texture_path := "user://drivemaster_material_test.png"
	var texture_image := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	texture_image.fill(Color(0.9, 0.2, 0.1, 1.0))
	if texture_image.save_png(texture_path) != OK:
		_fail("Could not create OBJ MTL texture fixture.")
		return
	var mtl_file := FileAccess.open(material_mtl_path, FileAccess.WRITE)
	if mtl_file == null:
		_fail("Could not create OBJ material library fixture.")
		return
	mtl_file.store_string("newmtl test_glass\nKd 0.1 0.4 0.8\nd 0.4\nNs 128\nmap_Kd drivemaster_material_test.png\n")
	mtl_file.close()
	var material_obj := FileAccess.open(material_obj_path, FileAccess.WRITE)
	if material_obj == null:
		_fail("Could not create OBJ material fixture.")
		return
	material_obj.store_string(
		"mtllib drivemaster_material_test.mtl\n" +
		"o GlassPanel\nusemtl test_glass\n" +
		"v -1 0 -1\nv 1 0 -1\nv 1 1 1\nv -1 1 1\n" +
		"f 1 2 3\nf 1 3 4\n"
	)
	material_obj.close()
	var material_result: Dictionary = importer.load_vehicle_model(material_obj_path)
	if not material_result.get("ok", false):
		_fail("OBJ material library import failed: " + str(material_result.get("error", "unknown error")))
		return
	var material_root: Node3D = material_result["root"]
	var material_mesh_instance := material_root.get_child(0).get_child(0) as MeshInstance3D
	if material_mesh_instance == null or material_mesh_instance.mesh.get_surface_count() != 1:
		_fail("OBJ material fixture did not produce its expected mesh surface.")
		return
	var imported_material := material_mesh_instance.mesh.surface_get_material(0) as StandardMaterial3D
	if imported_material == null or not is_equal_approx(imported_material.albedo_color.r, 0.1):
		_fail("OBJ MTL diffuse color was not applied.")
		return
	if imported_material.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA or not is_equal_approx(imported_material.albedo_color.a, 0.4):
		_fail("OBJ MTL alpha transparency was not applied.")
		return
	if imported_material.albedo_texture == null:
		_fail("OBJ MTL diffuse texture map was not loaded.")
		return
	material_root.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(material_obj_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(material_mtl_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(texture_path))

	var gltf_fixture_root := Node3D.new()
	var gltf_fixture_mesh := MeshInstance3D.new()
	var gltf_fixture_box := BoxMesh.new()
	gltf_fixture_box.size = Vector3(2.0, 1.0, 4.0)
	gltf_fixture_mesh.mesh = gltf_fixture_box
	gltf_fixture_root.add_child(gltf_fixture_mesh)
	var gltf_document := GLTFDocument.new()
	var gltf_state := GLTFState.new()
	if gltf_document.append_from_scene(gltf_fixture_root, gltf_state) != OK:
		_fail("Could not encode the glTF importer fixture.")
		return
	var glb_fixture_path := "user://drivemaster_import_test.glb"
	if gltf_document.write_to_filesystem(gltf_state, glb_fixture_path) != OK:
		_fail("Could not write the binary glTF importer fixture.")
		return
	var glb_result: Dictionary = importer.load_vehicle_model(glb_fixture_path)
	if not glb_result.get("ok", false):
		_fail("GLB runtime import failed: " + str(glb_result.get("error", "unknown error")))
		return
	var glb_geometry: Dictionary = importer.collect_vehicle_geometry(glb_result["root"])
	if int(glb_geometry.get("vertex_count", 0)) < 8:
		_fail("GLB runtime import did not expose its mesh vertices.")
		return
	glb_result["root"].free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(glb_fixture_path))

	var gltf_fixture_path := "user://drivemaster_import_test.gltf"
	var gltf_fixture_state := GLTFState.new()
	if gltf_document.append_from_scene(gltf_fixture_root, gltf_fixture_state) != OK:
		_fail("Could not encode the JSON glTF importer fixture.")
		return
	if gltf_document.write_to_filesystem(gltf_fixture_state, gltf_fixture_path) != OK:
		_fail("Could not write the JSON glTF importer fixture.")
		return
	var gltf_result: Dictionary = importer.load_vehicle_model(gltf_fixture_path)
	if not gltf_result.get("ok", false):
		_fail("glTF runtime import failed: " + str(gltf_result.get("error", "unknown error")))
		return
	gltf_result["root"].free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(gltf_fixture_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://drivemaster_import_test.bin"))
	gltf_fixture_root.free()

	var part_counts: Dictionary = parts_geometry["part_counts"]
	if int(part_counts.get("wheel", 0)) != 4:
		_fail("Automatic wheel classification did not find four named wheel meshes: %s" % str(part_counts))
		return
	if int(part_counts.get("door", 0)) != 1 or int(part_counts.get("glass", 0)) != 1:
		_fail("Automatic door/glass classification failed: %s" % str(part_counts))
		return

	var wheel_bindings: Array = parts_geometry["wheel_bindings"]
	var front_wheel: MeshInstance3D = wheel_bindings[0]["instance"]
	var original_front_basis := front_wheel.transform.basis
	importer.animate_wheels(parts_geometry, Vector3.ZERO, 0.7, 1.0 / 60.0)
	if front_wheel.transform.basis.is_equal_approx(original_front_basis):
		_fail("Front wheel steering did not update a detected wheel mesh.")
		return

	# Exercise the exact per-part attachment-node and attachment-beam path.
	var deformable_bindings: Array = parts_geometry["deformable_part_bindings"]
	if deformable_bindings.size() != 6:
		_fail("Expected six independent wheel/door/glass attachment descriptors.")
		return

	var damage_nodes := PackedByteArray()
	damage_nodes.resize(73 * 16)
	var damage_rest_nodes := PackedByteArray()
	damage_rest_nodes.resize(73 * 16)
	var damage_beams := PackedByteArray()
	damage_beams.resize(198 * 40)
	for part_index in range(deformable_bindings.size()):
		var binding: Dictionary = deformable_bindings[part_index]
		var attachment_node_index := 67 + part_index
		var attachment_beam_index := 192 + part_index
		binding["attachment_node_index"] = attachment_node_index
		binding["attachment_beam_index"] = attachment_beam_index
		damage_nodes.encode_float(attachment_node_index * 16, 1.0)
		var beam_offset := attachment_beam_index * 40
		damage_beams.encode_u32(beam_offset, 0)
		damage_beams.encode_u32(beam_offset + 4, attachment_node_index)
		damage_beams.encode_float(beam_offset + 8, 1.0)
		damage_beams.encode_float(beam_offset + 12, 0.35)
		damage_beams.encode_float(beam_offset + 16, 0.12)
		damage_beams.encode_float(beam_offset + 20, 0.35)
		damage_beams.encode_float(beam_offset + 24, 8.0)
		damage_beams.encode_u32(beam_offset + 32, 1 if part_index == 0 else 0)

	parts_body.linear_velocity = Vector3(3.0, 0.0, 0.0)
	parts_body.angular_velocity = Vector3(0.0, 2.0, 0.0)
	var detached_count := importer.detach_damaged_parts(
		parts_geometry,
		{"nodes": damage_nodes, "rest_nodes": damage_rest_nodes, "beams": damage_beams},
		parts_body
	)
	if detached_count != 6:
		_fail("Expected all six damaged part attachments to detach; got %d." % detached_count)
		return
	for binding in parts_geometry["mesh_bindings"]:
		if str(binding["part_kind"]) != "body" and not bool(binding.get("detached", false)):
			_fail("A classified detachable mesh did not enter the detached state.")
			return
	for binding in deformable_bindings:
		var debris: RigidBody3D = binding.get("debris_body")
		if not is_instance_valid(debris):
			_fail("A detached part did not receive a debris rigid body.")
			return
		if debris.linear_velocity.length() < 1.0 or debris.angular_velocity.y <= 2.0:
			_fail("Detached debris did not inherit the vehicle's movement and angular velocity.")
			return

	var restored_count := importer.restore_detached_parts(parts_geometry)
	if restored_count != 6:
		_fail("Expected six detached meshes to restore on reset; got %d." % restored_count)
		return
	for binding in deformable_bindings:
		if bool(binding.get("detached", true)):
			_fail("A detached mesh remained marked as detached after restoration.")
			return
		var restored_instance: MeshInstance3D = binding["instance"]
		if restored_instance.get_parent() != binding["original_parent"]:
			_fail("A detached mesh did not return to its original scene parent.")
			return

	var unsupported: Dictionary = importer.load_vehicle_model("res://tests/assets/not_a_vehicle.xyz")
	if unsupported.get("ok", false):
		_fail("Unsupported file extensions must be rejected.")
		return

	print("DriveMaster OBJ import: passed")
	print("Named multi-object OBJ part import: passed")
	print("OBJ MTL diffuse color, alpha and texture import: passed")
	print("GLB and glTF runtime import: passed")
	print("Automatic wheel/door/glass classification: passed")
	print("Imported wheel steering animation: passed")
	print("NexLang attachment node/beam driven part detachment: passed")
	print("Detached part reset/restoration: passed")
	print("DriveMaster ASCII STL import: passed")
	print("DriveMaster ASCII PLY import: passed")
	print("DriveMaster binary STL import: passed")
	print("DriveMaster binary PLY import: passed")
	print("Scene traversal and root-local vertex packing: passed")
	print("Fixed-capacity auto-rig buffer preparation: passed")
	print("Weighted node-to-mesh deformation application: passed")
	print("Unsupported format rejection: passed")
	root.free()
	quit(0)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)

func _write_binary_stl(path: String) -> bool:
	var triangles := [
		[Vector3(-2, -0.5, -1), Vector3(2, -0.5, -1), Vector3(2, 0.5, -1)],
		[Vector3(-2, -0.5, 1), Vector3(2, 0.5, 1), Vector3(-2, 0.5, 1)]
	]
	var bytes := PackedByteArray()
	bytes.resize(84 + triangles.size() * 50)
	bytes.encode_u32(80, triangles.size())
	var offset := 84
	for triangle in triangles:
		offset += 12 # Skip the per-facet normal.
		for vertex in triangle:
			bytes.encode_float(offset, vertex.x)
			bytes.encode_float(offset + 4, vertex.y)
			bytes.encode_float(offset + 8, vertex.z)
			offset += 12
		offset += 2 # Skip the attribute byte count.
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_buffer(bytes)
	file.close()
	return true


func _write_binary_ply(path: String) -> bool:
	var header := "ply\nformat binary_little_endian 1.0\nelement vertex 4\nproperty float x\nproperty float y\nproperty float z\nelement face 2\nproperty list uchar int vertex_indices\nend_header\n"
	var vertices := [
		Vector3(-2, -0.5, -1), Vector3(2, -0.5, -1),
		Vector3(0, 0.5, -1), Vector3(0, 0, 1)
	]
	var bytes := PackedByteArray()
	bytes.resize(vertices.size() * 12 + 26)
	var offset := 0
	for vertex in vertices:
		bytes.encode_float(offset, vertex.x)
		bytes.encode_float(offset + 4, vertex.y)
		bytes.encode_float(offset + 8, vertex.z)
		offset += 12
	bytes[offset] = 3
	bytes.encode_u32(offset + 1, 0)
	bytes.encode_u32(offset + 5, 1)
	bytes.encode_u32(offset + 9, 2)
	offset += 13
	bytes[offset] = 3
	bytes.encode_u32(offset + 1, 0)
	bytes.encode_u32(offset + 5, 2)
	bytes.encode_u32(offset + 9, 3)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(header)
	file.store_buffer(bytes)
	file.close()
	return true


func _write_multi_object_obj(path: String) -> bool:
	var lines := PackedStringArray()
	var next_index := 1
	next_index = _append_obj_box(lines, "Main_Body", Vector3.ZERO, Vector3(4.0, 1.0, 2.0), next_index)
	next_index = _append_obj_box(lines, "Wheel_Front_Left", Vector3(-1.5, -0.25, 0.75), Vector3(0.7, 0.3, 0.7), next_index)
	next_index = _append_obj_box(lines, "Wheel_Front_Right", Vector3(1.5, -0.25, 0.75), Vector3(0.7, 0.3, 0.7), next_index)
	next_index = _append_obj_box(lines, "Wheel_Rear_Left", Vector3(-1.5, -0.25, -0.75), Vector3(0.7, 0.3, 0.7), next_index)
	next_index = _append_obj_box(lines, "Wheel_Rear_Right", Vector3(1.5, -0.25, -0.75), Vector3(0.7, 0.3, 0.7), next_index)
	next_index = _append_obj_box(lines, "Door_Left", Vector3(-1.8, 0.25, 0.0), Vector3(0.16, 0.7, 0.8), next_index)
	next_index = _append_obj_box(lines, "Windshield", Vector3(0.0, 0.65, 0.8), Vector3(1.2, 0.45, 0.08), next_index, "vehicle_glass")
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string("\n".join(lines) + "\n")
	file.close()
	return true


func _append_obj_box(
	lines: PackedStringArray,
	group_name: String,
	center: Vector3,
	size: Vector3,
	first_index: int,
	material_name: String = ""
) -> int:
	lines.append("o " + group_name)
	if not material_name.is_empty():
		lines.append("usemtl " + material_name)
	var half := size * 0.5
	var corners := [
		Vector3(-half.x, -half.y, -half.z),
		Vector3(half.x, -half.y, -half.z),
		Vector3(-half.x, half.y, -half.z),
		Vector3(half.x, half.y, -half.z),
		Vector3(-half.x, -half.y, half.z),
		Vector3(half.x, -half.y, half.z),
		Vector3(-half.x, half.y, half.z),
		Vector3(half.x, half.y, half.z)
	]
	for corner in corners:
		var point: Vector3 = center + corner
		lines.append("v %.5f %.5f %.5f" % [point.x, point.y, point.z])
	var a := first_index
	lines.append("f %d %d %d %d" % [a, a + 2, a + 3, a + 1])
	lines.append("f %d %d %d %d" % [a + 4, a + 5, a + 7, a + 6])
	lines.append("f %d %d %d %d" % [a, a + 1, a + 5, a + 4])
	lines.append("f %d %d %d %d" % [a + 2, a + 6, a + 7, a + 3])
	lines.append("f %d %d %d %d" % [a, a + 4, a + 6, a + 2])
	lines.append("f %d %d %d %d" % [a + 1, a + 3, a + 7, a + 5])
	return first_index + 8
