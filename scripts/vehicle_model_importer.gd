extends RefCounted
class_name DriveMasterVehicleModelImporter

## Normalizes supported model formats to root-local vertex buffers that the
## NexLang auto-rig routine can process. Physics remains in the NexLang library.

const MAX_MODEL_VERTICES := 100000
const NODE_CAPACITY := 45
const BEAM_CAPACITY := 128
const VERTEX_MAP_STRIDE := 32
const SUPPORTED_EXTENSIONS := ["glb", "gltf", "obj", "stl", "ply", "fbx", "dae", "blend"]
const RUNTIME_GLT_FORMATS := ["glb", "gltf"]
const IMPORTED_SCENE_FORMATS := ["fbx", "dae", "blend"]


func get_supported_formats() -> PackedStringArray:
	return PackedStringArray(SUPPORTED_EXTENSIONS)


func load_vehicle_model(path: String) -> Dictionary:
	var extension := path.get_extension().to_lower()
	if not SUPPORTED_EXTENSIONS.has(extension):
		return {
			"ok": false,
			"error": "Unsupported model format '.%s'. Supported formats: %s" % [
				extension,
				", ".join(PackedStringArray(SUPPORTED_EXTENSIONS))
			]
		}

	var root := Node3D.new()
	root.name = "ImportedVehicleRoot"
	var loaded_node: Node3D

	if RUNTIME_GLT_FORMATS.has(extension):
		loaded_node = _load_gltf_scene(path)
	elif extension == "obj":
		loaded_node = _load_obj_scene(path)
	elif extension == "stl":
		loaded_node = _load_stl_scene(path)
	elif extension == "ply":
		loaded_node = _load_ply_scene(path)
	elif IMPORTED_SCENE_FORMATS.has(extension):
		loaded_node = _load_imported_scene(path)
	else:
		loaded_node = null

	if loaded_node == null:
		root.free()
		return {
			"ok": false,
			"error": "Could not import '%s'. Check the file and required editor importer." % path
		}

	root.add_child(loaded_node)
	return {
		"ok": true,
		"root": root,
		"format": extension,
		"source_path": path
	}


func _load_gltf_scene(path: String) -> Node3D:
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var error := document.append_from_file(path, state)
	if error != OK:
		push_warning("DriveMaster glTF import failed (%s): %s" % [error, path])
		return null
	var generated := document.generate_scene(state)
	if generated == null:
		return null
	if generated is Node3D:
		return generated
	var wrapper := Node3D.new()
	wrapper.add_child(generated)
	return wrapper


func _load_imported_scene(path: String) -> Node3D:
	# FBX, DAE and BLEND are handled by Godot's project import pipeline.
	# This path expects the source asset to be inside the project and imported.
	var resource := ResourceLoader.load(path)
	if resource is PackedScene:
		var scene_instance: Node = resource.instantiate()
		if scene_instance is Node3D:
			return scene_instance as Node3D
		var wrapper := Node3D.new()
		wrapper.add_child(scene_instance)
		return wrapper
	if resource is Mesh:
		var mesh_instance := MeshInstance3D.new()
		mesh_instance.mesh = resource
		var wrapper := Node3D.new()
		wrapper.add_child(mesh_instance)
		return wrapper
	push_warning("DriveMaster expects an imported PackedScene or Mesh at: " + path)
	return null


func _load_obj_scene(path: String) -> Node3D:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("Cannot open OBJ file: " + path)
		return null

	var source_positions := PackedVector3Array()
	var triangle_vertices := PackedVector3Array()
	var triangle_normals := PackedVector3Array()
	var line_number := 0

	while not file.eof_reached():
		line_number += 1
		var line := file.get_line().strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		var tokens := line.replace("\t", " ").split(" ", false)
		if tokens.is_empty():
			continue

		match tokens[0]:
			"v":
				if tokens.size() < 4:
					push_warning("OBJ vertex is incomplete at line %d." % line_number)
					return null
				if not tokens[1].is_valid_float() or not tokens[2].is_valid_float() or not tokens[3].is_valid_float():
					push_warning("OBJ vertex contains an invalid coordinate at line %d." % line_number)
					return null
				source_positions.append(Vector3(float(tokens[1]), float(tokens[2]), float(tokens[3])))
			"f":
				if tokens.size() < 4:
					continue
				var face_indices := PackedInt32Array()
				for token_index in range(1, tokens.size()):
					var components := tokens[token_index].split("/", true)
					if components.is_empty() or not components[0].is_valid_int():
						push_warning("OBJ face index is invalid at line %d." % line_number)
						return null
					var raw_index := int(components[0])
					var resolved_index := raw_index - 1 if raw_index > 0 else source_positions.size() + raw_index
					if resolved_index < 0 or resolved_index >= source_positions.size():
						push_warning("OBJ face index is out of range at line %d." % line_number)
						return null
					face_indices.append(resolved_index)

				# Fan triangulation handles convex polygons with more than three corners.
				for corner in range(1, face_indices.size() - 1):
					var a := source_positions[face_indices[0]]
					var b := source_positions[face_indices[corner]]
					var c := source_positions[face_indices[corner + 1]]
					var normal := (b - a).cross(c - a)
					if normal.length_squared() > 0.0000001:
						normal = normal.normalized()
					else:
						normal = Vector3.UP
					triangle_vertices.append(a)
					triangle_vertices.append(b)
					triangle_vertices.append(c)
					triangle_normals.append(normal)
					triangle_normals.append(normal)
					triangle_normals.append(normal)

	if triangle_vertices.is_empty():
		push_warning("OBJ contains no triangle faces: " + path)
		return null
	if triangle_vertices.size() > MAX_MODEL_VERTICES:
		push_warning("OBJ exceeds the %d-vertex safety limit." % MAX_MODEL_VERTICES)
		return null

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = triangle_vertices
	arrays[Mesh.ARRAY_NORMAL] = triangle_normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "OBJMesh"
	mesh_instance.mesh = mesh
	var root := Node3D.new()
	root.add_child(mesh_instance)
	return root


func _load_stl_scene(path: String) -> Node3D:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("Cannot open STL file: " + path)
		return null

	var triangle_vertices := PackedVector3Array()
	var file_length := file.get_length()
	if file_length >= 84:
		var header := file.get_buffer(80)
		var count_bytes := file.get_buffer(4)
		var triangle_count := int(count_bytes.decode_u32(0))
		var expected_length := 84 + triangle_count * 50
		if triangle_count > 0 and expected_length == file_length:
			# Binary STL: 80-byte header, triangle count, then 50-byte records.
			for triangle_index in range(triangle_count):
				var record := file.get_buffer(50)
				if record.size() != 50:
					return null
				for corner in range(3):
					var offset := 12 + corner * 12
					var vertex := Vector3(
						record.decode_float(offset),
						record.decode_float(offset + 4),
						record.decode_float(offset + 8)
					)
					if not _is_finite_vector3(vertex):
						push_warning("Binary STL contains a non-finite vertex.")
						return null
					triangle_vertices.append(vertex)
		else:
			# ASCII STL may have a long header; rewind and parse its vertex records.
			file.seek(0)
			triangle_vertices = _read_ascii_stl_vertices(file)
	else:
		file.seek(0)
		triangle_vertices = _read_ascii_stl_vertices(file)

	if triangle_vertices.is_empty() or triangle_vertices.size() % 3 != 0:
		push_warning("STL contains no valid triangle faces: " + path)
		return null
	if triangle_vertices.size() > MAX_MODEL_VERTICES:
		push_warning("STL exceeds the %d-vertex safety limit." % MAX_MODEL_VERTICES)
		return null
	return _create_triangle_mesh_scene(triangle_vertices, "STLMesh")


func _read_ascii_stl_vertices(file: FileAccess) -> PackedVector3Array:
	var vertices := PackedVector3Array()
	while not file.eof_reached():
		var tokens := file.get_line().strip_edges().split(" ", false)
		if tokens.size() < 4 or tokens[0] != "vertex":
			continue
		if not tokens[1].is_valid_float() or not tokens[2].is_valid_float() or not tokens[3].is_valid_float():
			return PackedVector3Array()
		var vertex := Vector3(float(tokens[1]), float(tokens[2]), float(tokens[3]))
		if not _is_finite_vector3(vertex):
			return PackedVector3Array()
		vertices.append(vertex)
		if vertices.size() > MAX_MODEL_VERTICES:
			return PackedVector3Array()
	return vertices


func _load_ply_scene(path: String) -> Node3D:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("Cannot open PLY file: " + path)
		return null

	var format_name := ""
	var vertex_count := -1
	var face_count := -1
	var vertex_property_types := PackedStringArray()
	var vertex_property_names := PackedStringArray()
	var face_count_type := "uchar"
	var face_index_type := "int"
	var current_element := ""
	var header_finished := false

	while not file.eof_reached():
		var line := file.get_line().strip_edges()
		if line == "end_header":
			header_finished = true
			break
		var tokens := line.split(" ", false)
		if tokens.is_empty():
			continue
		match tokens[0]:
			"format":
				if tokens.size() >= 2:
					format_name = tokens[1]
			"element":
				if tokens.size() >= 3:
					current_element = tokens[1]
					if current_element == "vertex":
						vertex_count = int(tokens[2])
					elif current_element == "face":
						face_count = int(tokens[2])
			"property":
				if current_element == "vertex" and tokens.size() == 3:
					vertex_property_types.append(tokens[1])
					vertex_property_names.append(tokens[2])
				elif current_element == "face" and tokens.size() >= 5 and tokens[1] == "list":
					face_count_type = tokens[2]
					face_index_type = tokens[3]

	if not header_finished or not ["ascii", "binary_little_endian"].has(format_name):
		push_warning("PLY must use ASCII or binary_little_endian encoding: " + path)
		return null
	if vertex_count < 4 or vertex_count > MAX_MODEL_VERTICES:
		push_warning("PLY has an invalid vertex count: " + path)
		return null
	if face_count < 1 or face_count > MAX_MODEL_VERTICES:
		push_warning("PLY has an invalid face count: " + path)
		return null

	var x_index := vertex_property_names.find("x")
	var y_index := vertex_property_names.find("y")
	var z_index := vertex_property_names.find("z")
	if x_index < 0 or y_index < 0 or z_index < 0:
		push_warning("PLY vertex properties must include x, y and z.")
		return null

	var positions := PackedVector3Array()
	if format_name == "ascii":
		for vertex_index in range(vertex_count):
			if file.eof_reached():
				return null
			var tokens := file.get_line().strip_edges().split(" ", false)
			if tokens.size() < vertex_property_names.size():
				return null
			if not tokens[x_index].is_valid_float() or not tokens[y_index].is_valid_float() or not tokens[z_index].is_valid_float():
				return null
			var point := Vector3(float(tokens[x_index]), float(tokens[y_index]), float(tokens[z_index]))
			if not _is_finite_vector3(point):
				return null
			positions.append(point)
	else:
		file.big_endian = false
		for vertex_index in range(vertex_count):
			var coordinates := PackedFloat64Array()
			coordinates.resize(3)
			for property_index in range(vertex_property_names.size()):
				var value := _read_ply_scalar(file, vertex_property_types[property_index])
				if file.get_error() != OK and file.get_position() > file.get_length():
					return null
				match vertex_property_names[property_index]:
					"x":
						coordinates[0] = value
					"y":
						coordinates[1] = value
					"z":
						coordinates[2] = value
			var point := Vector3(coordinates[0], coordinates[1], coordinates[2])
			if not _is_finite_vector3(point):
				return null
			positions.append(point)

	var triangle_vertices := PackedVector3Array()
	for face_index in range(face_count):
		var indices := PackedInt32Array()
		if format_name == "ascii":
			if file.eof_reached():
				return null
			var tokens := file.get_line().strip_edges().split(" ", false)
			if tokens.is_empty() or not tokens[0].is_valid_int():
				return null
			var polygon_size := int(tokens[0])
			if polygon_size < 3 or tokens.size() < polygon_size + 1:
				return null
			for index in range(polygon_size):
				if not tokens[index + 1].is_valid_int():
					return null
				indices.append(int(tokens[index + 1]))
		else:
			var polygon_size := int(_read_ply_scalar(file, face_count_type))
			if polygon_size < 3 or polygon_size > 10000:
				return null
			for index in range(polygon_size):
				indices.append(int(_read_ply_scalar(file, face_index_type)))
		for vertex_id in indices:
			if vertex_id < 0 or vertex_id >= positions.size():
				return null
		for corner in range(1, indices.size() - 1):
			triangle_vertices.append(positions[indices[0]])
			triangle_vertices.append(positions[indices[corner]])
			triangle_vertices.append(positions[indices[corner + 1]])
	if triangle_vertices.is_empty() or triangle_vertices.size() > MAX_MODEL_VERTICES:
		return null
	return _create_triangle_mesh_scene(triangle_vertices, "PLYMesh")


func _read_ply_scalar(file: FileAccess, type_name: String) -> float:
	match type_name:
		"char", "int8":
			return float(file.get_8())
		"uchar", "uint8":
			return float(file.get_8() & 0xff)
		"short", "int16":
			return float(file.get_16())
		"ushort", "uint16":
			return float(file.get_16() & 0xffff)
		"int", "int32":
			return float(file.get_32())
		"uint", "uint32":
			return float(file.get_32() & 0xffffffff)
		"float", "float32":
			return file.get_float()
		"double", "float64":
			return file.get_double()
		_:
			push_warning("Unsupported PLY scalar property type: " + type_name)
			return NAN


func _create_triangle_mesh_scene(vertices: PackedVector3Array, mesh_name: String) -> Node3D:
	var normals := PackedVector3Array()
	for triangle_index in range(0, vertices.size(), 3):
		var a := vertices[triangle_index]
		var b := vertices[triangle_index + 1]
		var c := vertices[triangle_index + 2]
		var normal := (b - a).cross(c - a)
		if normal.length_squared() > 0.0000001:
			normal = normal.normalized()
		else:
			normal = Vector3.UP
		normals.append(normal)
		normals.append(normal)
		normals.append(normal)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = mesh_name
	mesh_instance.mesh = mesh
	var root := Node3D.new()
	root.add_child(mesh_instance)
	return root


func _is_finite_vector3(value: Vector3) -> bool:
	return is_finite(value.x) and is_finite(value.y) and is_finite(value.z)


func collect_vehicle_geometry(root: Node3D) -> Dictionary:
	if not is_instance_valid(root):
		return {"ok": false, "error": "A valid Node3D root is required."}

	var position_values := PackedFloat32Array()
	var bindings: Array[Dictionary] = []
	for child in root.get_children():
		_collect_node_geometry(child, Transform3D.IDENTITY, position_values, bindings)

	var vertex_count := position_values.size() / 3
	if vertex_count < 4:
		return {"ok": false, "error": "The imported model must contain at least four mesh vertices."}
	if vertex_count > MAX_MODEL_VERTICES:
		return {
			"ok": false,
			"error": "Model has %d vertices; the current auto-rig limit is %d." % [
				vertex_count, MAX_MODEL_VERTICES
			]
		}

	# Infer the vehicle's principal axes from its bounding-box dimensions.
	# Longest axis becomes canonical length (Z), shortest becomes height (Y),
	# and the remaining axis becomes width (X).
	var minimum := Vector3(INF, INF, INF)
	var maximum := Vector3(-INF, -INF, -INF)
	for index in range(vertex_count):
		var source := index * 3
		var point := Vector3(
			position_values[source],
			position_values[source + 1],
			position_values[source + 2]
		)
		minimum = minimum.min(point)
		maximum = maximum.max(point)
	var extents := maximum - minimum
	var length_axis := 0
	for axis in range(1, 3):
		if extents[axis] > extents[length_axis]:
			length_axis = axis
	var height_axis := -1
	for axis in range(3):
		if axis == length_axis:
			continue
		if height_axis == -1 or extents[axis] < extents[height_axis]:
			height_axis = axis
	var width_axis := 3 - length_axis - height_axis
	var canonical_axes := PackedInt32Array([width_axis, height_axis, length_axis])
	var canonical_positions := PackedFloat32Array()
	canonical_positions.resize(position_values.size())
	for index in range(vertex_count):
		var source := index * 3
		var root_vertex := Vector3(
			position_values[source],
			position_values[source + 1],
			position_values[source + 2]
		)
		canonical_positions[source] = root_vertex[width_axis]
		canonical_positions[source + 1] = root_vertex[height_axis]
		canonical_positions[source + 2] = root_vertex[length_axis]

	var vertex_bytes := PackedByteArray()
	vertex_bytes.resize(vertex_count * 12)
	for index in range(vertex_count):
		var source := index * 3
		var target := index * 12
		vertex_bytes.encode_float(target, canonical_positions[source])
		vertex_bytes.encode_float(target + 4, canonical_positions[source + 1])
		vertex_bytes.encode_float(target + 8, canonical_positions[source + 2])

	return {
		"ok": true,
		"vertex_count": vertex_count,
		"position_values": canonical_positions,
		"canonical_axes": canonical_axes,
		"root_bounds": {"minimum": minimum, "maximum": maximum},
		"vertex_bytes": vertex_bytes,
		"mesh_bindings": bindings
	}


func _collect_node_geometry(
	node: Node,
	parent_transform: Transform3D,
	position_values: PackedFloat32Array,
	bindings: Array[Dictionary]
) -> void:
	var local_to_root := parent_transform
	if node is Node3D:
		local_to_root = parent_transform * (node as Node3D).transform
	if node is MeshInstance3D and node.mesh != null:
		var instance := node as MeshInstance3D
		var mesh := instance.mesh
		var surfaces: Array[Dictionary] = []
		for surface_index in range(mesh.get_surface_count()):
			var arrays: Array = mesh.surface_get_arrays(surface_index)
			if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX] == null:
				continue
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var vertex_start := position_values.size() / 3
			for vertex in vertices:
				var root_vertex := local_to_root * vertex
				position_values.append(root_vertex.x)
				position_values.append(root_vertex.y)
				position_values.append(root_vertex.z)
			surfaces.append({
				"surface_index": surface_index,
				"arrays": arrays.duplicate(true),
				"original_vertices": vertices.duplicate(),
				"root_from_mesh": local_to_root,
				"vertex_start": vertex_start,
				"primitive": mesh.surface_get_primitive_type(surface_index),
				"material": mesh.surface_get_material(surface_index)
			})
		if not surfaces.is_empty():
			bindings.append({
				"instance": instance,
				"original_mesh": mesh,
				"surfaces": surfaces
			})

	for child in node.get_children():
		_collect_node_geometry(child, local_to_root, position_values, bindings)


func create_auto_rig_buffers(geometry: Dictionary) -> Dictionary:
	if not bool(geometry.get("ok", false)):
		return {"ok": false, "error": "Geometry was not collected successfully."}
	var vertex_count := int(geometry.get("vertex_count", 0))
	if vertex_count < 4 or vertex_count > MAX_MODEL_VERTICES:
		return {"ok": false, "error": "Vertex count is outside the supported range."}

	var node_bytes := PackedByteArray()
	node_bytes.resize(NODE_CAPACITY * 16)
	var beam_bytes := PackedByteArray()
	beam_bytes.resize(BEAM_CAPACITY * 40)
	var map_bytes := PackedByteArray()
	map_bytes.resize(vertex_count * VERTEX_MAP_STRIDE)
	var summary_bytes := PackedByteArray()
	summary_bytes.resize(8)

	return {
		"ok": true,
		"vertices": geometry["vertex_bytes"].duplicate(),
		"nodes": node_bytes,
		"rest_nodes": PackedByteArray(),
		"beams": beam_bytes,
		"vertex_map": map_bytes,
		"summary": summary_bytes,
		"vertex_count": vertex_count
	}


func capture_rest_nodes(buffers: Dictionary) -> bool:
	var nodes: PackedByteArray = buffers.get("nodes", PackedByteArray())
	if nodes.size() < NODE_CAPACITY * 16:
		return false
	buffers["rest_nodes"] = nodes.duplicate()
	return true


func apply_deformation(geometry: Dictionary, buffers: Dictionary) -> bool:
	if not bool(geometry.get("ok", false)) or not bool(buffers.get("ok", false)):
		return false
	var node_bytes: PackedByteArray = buffers.get("nodes", PackedByteArray())
	var rest_node_bytes: PackedByteArray = buffers.get("rest_nodes", PackedByteArray())
	var map_bytes: PackedByteArray = buffers.get("vertex_map", PackedByteArray())
	var vertex_count := int(geometry.get("vertex_count", 0))
	if node_bytes.size() < NODE_CAPACITY * 16 or rest_node_bytes.size() < NODE_CAPACITY * 16:
		return false
	if map_bytes.size() < vertex_count * VERTEX_MAP_STRIDE:
		return false

	for binding in geometry["mesh_bindings"]:
		var original_mesh: Mesh = binding["original_mesh"]
		var rebuilt_mesh := ArrayMesh.new()
		for surface in binding["surfaces"]:
			var arrays: Array = surface["arrays"].duplicate(true)
			var vertices: PackedVector3Array = surface["original_vertices"].duplicate()
			var root_from_mesh: Transform3D = surface["root_from_mesh"]
			var mesh_from_root := root_from_mesh.affine_inverse()
			var global_vertex_index := int(surface["vertex_start"])
			for local_index in range(vertices.size()):
				var map_offset := global_vertex_index + local_index
				var map_byte_offset := map_offset * VERTEX_MAP_STRIDE
				var original_root_vertex := root_from_mesh * vertices[local_index]
				var displacement := Vector3.ZERO
				for influence in range(4):
					var entry_offset := map_byte_offset + influence * 4
					var node_index := int(map_bytes.decode_u32(entry_offset))
					var weight := map_bytes.decode_float(map_byte_offset + 16 + influence * 4)
					if node_index >= NODE_CAPACITY:
						return false
					var node_offset := node_index * 16
					var current_position := Vector3(
						node_bytes.decode_float(node_offset),
						node_bytes.decode_float(node_offset + 4),
						node_bytes.decode_float(node_offset + 8)
					)
					var rest_position := Vector3(
						rest_node_bytes.decode_float(node_offset),
						rest_node_bytes.decode_float(node_offset + 4),
						rest_node_bytes.decode_float(node_offset + 8)
					)
					displacement += (current_position - rest_position) * weight
				var root_delta := _from_canonical(displacement, geometry["canonical_axes"])
				var deformed_root_vertex := original_root_vertex + root_delta
				vertices[local_index] = mesh_from_root * deformed_root_vertex

			var primitive := int(surface["primitive"])
			arrays[Mesh.ARRAY_VERTEX] = vertices
			if primitive == Mesh.PRIMITIVE_TRIANGLES:
				arrays[Mesh.ARRAY_NORMAL] = _recalculate_triangle_normals(
					vertices, arrays[Mesh.ARRAY_INDEX]
				)
				# Existing tangents no longer match the deformed vertex frame.
				arrays[Mesh.ARRAY_TANGENT] = null
			rebuilt_mesh.add_surface_from_arrays(primitive, arrays)
			var material: Material = surface["material"]
			if material != null:
				rebuilt_mesh.surface_set_material(rebuilt_mesh.get_surface_count() - 1, material)
		var instance: MeshInstance3D = binding["instance"]
		if is_instance_valid(instance):
			instance.mesh = rebuilt_mesh
	return true

func _from_canonical(value: Vector3, axes: PackedInt32Array) -> Vector3:
	var root_components := [0.0, 0.0, 0.0]
	root_components[axes[0]] = value.x
	root_components[axes[1]] = value.y
	root_components[axes[2]] = value.z
	return Vector3(root_components[0], root_components[1], root_components[2])


func _recalculate_triangle_normals(
	vertices: PackedVector3Array,
	raw_indices: Variant
) -> PackedVector3Array:
	var normals := PackedVector3Array()
	normals.resize(vertices.size())
	for vertex_index in range(normals.size()):
		normals[vertex_index] = Vector3.ZERO

	var indices := PackedInt32Array()
	if raw_indices != null:
		indices = raw_indices
	if indices.is_empty():
		for triangle_offset in range(0, vertices.size() - 2, 3):
			_accumulate_face_normal(vertices, normals, triangle_offset, triangle_offset + 1, triangle_offset + 2)
	else:
		for triangle_offset in range(0, indices.size() - 2, 3):
			var a := indices[triangle_offset]
			var b := indices[triangle_offset + 1]
			var c := indices[triangle_offset + 2]
			if a < 0 or b < 0 or c < 0 or a >= vertices.size() or b >= vertices.size() or c >= vertices.size():
				continue
			_accumulate_face_normal(vertices, normals, a, b, c)

	for vertex_index in range(normals.size()):
		if normals[vertex_index].length_squared() > 0.0000001:
			normals[vertex_index] = normals[vertex_index].normalized()
		else:
			normals[vertex_index] = Vector3.UP
	return normals


func _accumulate_face_normal(
	vertices: PackedVector3Array,
	normals: PackedVector3Array,
	a: int,
	b: int,
	c: int
) -> void:
	var face_normal := (vertices[b] - vertices[a]).cross(vertices[c] - vertices[a])
	if face_normal.length_squared() <= 0.0000001:
		return
	normals[a] += face_normal
	normals[b] += face_normal
	normals[c] += face_normal
