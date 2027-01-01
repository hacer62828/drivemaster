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
	if buffers["nodes"].size() != 45 * 16 or buffers["beams"].size() != 128 * 40:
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

	var unsupported: Dictionary = importer.load_vehicle_model("res://tests/assets/not_a_vehicle.xyz")
	if unsupported.get("ok", false):
		_fail("Unsupported file extensions must be rejected.")
		return

	print("DriveMaster OBJ import: passed")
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
