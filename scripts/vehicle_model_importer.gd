extends RefCounted
class_name DriveMasterVehicleModelImporter

## Normalizes supported model formats to root-local vertex buffers that the
## NexLang auto-rig routine can process. Physics remains in the NexLang library.

const MAX_MODEL_VERTICES := 100000
const NODE_CAPACITY := 67
const BEAM_CAPACITY := 192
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
	var group_vertices: Dictionary = {}
	var group_materials: Dictionary = {}
	var material_definitions: Dictionary = {}
	var group_order := PackedStringArray()
	var current_group := "OBJMesh"
	var current_material := ""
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
			"mtllib":
				for library_index in range(1, tokens.size()):
					var library_path := path.get_base_dir().path_join(tokens[library_index])
					material_definitions.merge(_read_obj_material_library(library_path), true)
			"v":
				if tokens.size() < 4:
					push_warning("OBJ vertex is incomplete at line %d." % line_number)
					return null
				if not tokens[1].is_valid_float() or not tokens[2].is_valid_float() or not tokens[3].is_valid_float():
					push_warning("OBJ vertex contains an invalid coordinate at line %d." % line_number)
					return null
				var position := Vector3(float(tokens[1]), float(tokens[2]), float(tokens[3]))
				if not _is_finite_vector3(position):
					push_warning("OBJ vertex is non-finite at line %d." % line_number)
					return null
				source_positions.append(position)
				if source_positions.size() > MAX_MODEL_VERTICES:
					push_warning("OBJ exceeds the %d source-vertex safety limit." % MAX_MODEL_VERTICES)
					return null
			"o", "g":
				var split_at := line.find(" ")
				if split_at >= 0:
					var object_name := line.substr(split_at + 1).strip_edges()
					if not object_name.is_empty():
						current_group = object_name
				current_material = ""
			"usemtl":
				var material_split := line.find(" ")
				if material_split >= 0:
					current_material = line.substr(material_split + 1).strip_edges()
					if not current_material.is_empty():
						if not group_materials.has(current_group):
							group_materials[current_group] = PackedStringArray()
						var material_list: PackedStringArray = group_materials[current_group]
						if not material_list.has(current_material):
							material_list.append(current_material)
						group_materials[current_group] = material_list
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

				if not group_vertices.has(current_group):
					group_vertices[current_group] = PackedVector3Array()
					group_order.append(current_group)
				var target_vertices: PackedVector3Array = group_vertices[current_group]
				for corner in range(1, face_indices.size() - 1):
					var a_vertex := source_positions[face_indices[0]]
					var b_vertex := source_positions[face_indices[corner]]
					var c_vertex := source_positions[face_indices[corner + 1]]
					target_vertices.append(a_vertex)
					target_vertices.append(b_vertex)
					target_vertices.append(c_vertex)
				group_vertices[current_group] = target_vertices
				if group_materials.has(current_group) and not current_material.is_empty():
					var tags: PackedStringArray = group_materials[current_group]
					if not tags.has(current_material):
						tags.append(current_material)
					group_materials[current_group] = tags

	var root := Node3D.new()
	root.name = "OBJImportedRoot"
	var total_triangles := 0
	for group_name in group_order:
		var vertices: PackedVector3Array = group_vertices[group_name]
		if vertices.is_empty() or vertices.size() % 3 != 0:
			continue
		total_triangles += vertices.size()
		if total_triangles > MAX_MODEL_VERTICES:
			root.free()
			push_warning("OBJ triangulated geometry exceeds the %d-vertex safety limit." % MAX_MODEL_VERTICES)
			return null
		var normals := PackedVector3Array()
		for triangle_index in range(0, vertices.size(), 3):
			var normal := (vertices[triangle_index + 1] - vertices[triangle_index]).cross(
				vertices[triangle_index + 2] - vertices[triangle_index]
			)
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

		if group_materials.has(group_name):
			var tags: PackedStringArray = group_materials[group_name]
			if not tags.is_empty():
				var material := StandardMaterial3D.new()
				material.resource_name = tags[0]
				if material_definitions.has(tags[0]):
					var definition: Dictionary = material_definitions[tags[0]]
					material.albedo_color = definition.get("color", Color.WHITE)
					material.roughness = float(definition.get("roughness", 0.65))
					var texture_path := str(definition.get("texture_path", ""))
					if not texture_path.is_empty():
						var texture_image := Image.load_from_file(texture_path)
						if texture_image != null and not texture_image.is_empty():
							material.albedo_texture = ImageTexture.create_from_image(texture_image)
						else:
							push_warning("OBJ MTL diffuse texture could not be loaded: " + texture_path)
					if float(definition.get("alpha", 1.0)) < 0.999:
						material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				elif tags[0].to_lower().contains("glass") or tags[0].to_lower().contains("window"):
					material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					material.albedo_color = Color(0.35, 0.72, 0.86, 0.42)
					material.roughness = 0.12
				mesh.surface_set_material(0, material)

		var mesh_instance := MeshInstance3D.new()
		mesh_instance.name = group_name
		mesh_instance.mesh = mesh
		root.add_child(mesh_instance)

	if root.get_child_count() == 0:
		root.free()
		push_warning("OBJ contains no triangle faces: " + path)
		return null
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

	var canonical_min := Vector3(minimum[width_axis], minimum[height_axis], minimum[length_axis])
	var canonical_max := Vector3(maximum[width_axis], maximum[height_axis], maximum[length_axis])
	var canonical_extents := canonical_max - canonical_min
	var wheel_bindings: Array[Dictionary] = []
	var deformable_part_bindings: Array[Dictionary] = []
	var part_counts := {"body": 0, "wheel": 0, "glass": 0, "door": 0, "panel": 0, "bumper": 0}
	for binding in bindings:
		var bounds_min: Vector3 = binding["bounds_min_root"]
		var bounds_max: Vector3 = binding["bounds_max_root"]
		var root_extents := bounds_max - bounds_min
		var part_extents := Vector3(
			root_extents[width_axis],
			root_extents[height_axis],
			root_extents[length_axis]
		)
		var center_root: Vector3 = binding["center_root"]
		var center_canonical := Vector3(
			center_root[width_axis],
			center_root[height_axis],
			center_root[length_axis]
		)
		var part_kind := str(binding["part_kind"])
		if part_kind == "body" and _looks_like_wheel(
			center_canonical, part_extents, canonical_min, canonical_max
		):
			part_kind = "wheel"
		binding["part_kind"] = part_kind
		binding["canonical_center"] = center_canonical
		binding["canonical_extents"] = part_extents
		binding["wheel_radius"] = maxf((part_extents.y + part_extents.z) * 0.25, 0.12)
		part_counts[part_kind] = int(part_counts.get(part_kind, 0)) + 1
		if part_kind == "wheel":
			wheel_bindings.append(binding)
		if ["wheel", "glass", "door", "panel", "bumper"].has(part_kind):
			binding["part_index"] = deformable_part_bindings.size()
			deformable_part_bindings.append(binding)

	var part_centers := PackedByteArray()
	part_centers.resize(deformable_part_bindings.size() * 12)
	var part_profiles := PackedByteArray()
	part_profiles.resize(deformable_part_bindings.size() * 20)
	for part_index in range(deformable_part_bindings.size()):
		var part_binding: Dictionary = deformable_part_bindings[part_index]
		var part_center: Vector3 = part_binding["canonical_center"]
		var profile: PackedFloat32Array = _part_attachment_profile(str(part_binding["part_kind"]))
		var center_offset := part_index * 12
		part_centers.encode_float(center_offset, part_center.x)
		part_centers.encode_float(center_offset + 4, part_center.y)
		part_centers.encode_float(center_offset + 8, part_center.z)
		var profile_offset := part_index * 20
		for profile_index in range(5):
			part_profiles.encode_float(profile_offset + profile_index * 4, profile[profile_index])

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
		"canonical_bounds": {"minimum": canonical_min, "maximum": canonical_max},
		"part_counts": part_counts,
		"wheel_bindings": wheel_bindings,
		"deformable_part_count": deformable_part_bindings.size(),
		"part_centers": part_centers,
		"part_profiles": part_profiles,
		"deformable_part_bindings": deformable_part_bindings,
		"mesh_bindings": bindings,
		"vertex_bytes": vertex_bytes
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
		var mesh_min := Vector3(INF, INF, INF)
		var mesh_max := Vector3(-INF, -INF, -INF)
		var material_names := PackedStringArray()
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
				mesh_min = mesh_min.min(root_vertex)
				mesh_max = mesh_max.max(root_vertex)
			var material: Material = mesh.surface_get_material(surface_index)
			if material != null and not material.resource_name.is_empty():
				material_names.append(material.resource_name.to_lower())
			surfaces.append({
				"surface_index": surface_index,
				"arrays": arrays.duplicate(true),
				"original_vertices": vertices.duplicate(),
				"root_from_mesh": local_to_root,
				"vertex_start": vertex_start,
				"primitive": Mesh.PRIMITIVE_TRIANGLES,
				"material": material
			})
		if not surfaces.is_empty():
			bindings.append({
				"instance": instance,
				"original_mesh": mesh,
				"surfaces": surfaces,
				"original_parent": instance.get_parent(),
				"original_transform": instance.transform,
				"debris_body": null,
				"mesh_name": instance.name,
				"material_names": material_names,
				"parent_to_root": parent_transform,
				"root_from_mesh": local_to_root,
				"bounds_min_root": mesh_min,
				"bounds_max_root": mesh_max,
				"center_root": (mesh_min + mesh_max) * 0.5,
				"part_kind": _classify_mesh_part(instance.name, material_names),
				"detached": false,
				"spin_angle": 0.0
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
	var node_count := int(buffers.get("node_count", NODE_CAPACITY))
	if node_count < NODE_CAPACITY:
		return false
	if node_bytes.size() < node_count * 16 or rest_node_bytes.size() < node_count * 16:
		return false
	if map_bytes.size() < vertex_count * VERTEX_MAP_STRIDE:
		return false

	for binding in geometry["mesh_bindings"]:
		if bool(binding.get("detached", false)):
			continue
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
					if node_index >= node_count:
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


func _classify_mesh_part(mesh_name: String, material_names: PackedStringArray) -> String:
	var label := mesh_name.to_lower()
	for material_name in material_names:
		label += " " + material_name
	if label.contains("wheel") or label.contains("tire") or label.contains("tyre") or label.contains("rim") or label.contains("alloy"):
		return "wheel"
	if label.contains("glass") or label.contains("window") or label.contains("windshield") or label.contains("windscreen"):
		return "glass"
	if label.contains("door"):
		return "door"
	if label.contains("bumper"):
		return "bumper"
	if label.contains("hood") or label.contains("bonnet") or label.contains("trunk") or label.contains("boot") or label.contains("fender") or label.contains("panel"):
		return "panel"
	return "body"


func _part_attachment_profile(part_kind: String) -> PackedFloat32Array:
	# Profile fields: stiffness, yield strain, break strain, damage rate,
	# inverse mass. They are defaults inferred from the component category.
	match part_kind:
		"wheel":
			return PackedFloat32Array([240.0, 0.34, 1.35, 2.8, 0.42])
		"glass":
			return PackedFloat32Array([0.22, 0.08, 0.24, 10.0, 0.95])
		"door":
			return PackedFloat32Array([125.0, 0.18, 0.62, 4.8, 0.55])
		"bumper":
			return PackedFloat32Array([72.0, 0.16, 0.48, 6.0, 0.72])
		"panel":
			return PackedFloat32Array([92.0, 0.20, 0.68, 4.2, 0.66])
		_:
			return PackedFloat32Array([100.0, 0.20, 0.70, 4.0, 0.60])


func _looks_like_wheel(
	center: Vector3,
	extents: Vector3,
	minimum: Vector3,
	maximum: Vector3
) -> bool:
	var diameter := maxf(minf(extents.y, extents.z), 0.001)
	var large_diameter := maxf(extents.y, extents.z)
	var thickness_ratio := extents.x / large_diameter if large_diameter > 0.001 else 1.0
	var roundness := large_diameter / diameter
	var near_side := center.x <= minimum.x + (maximum.x - minimum.x) * 0.38 \
		or center.x >= maximum.x - (maximum.x - minimum.x) * 0.38
	var near_end := center.z <= minimum.z + (maximum.z - minimum.z) * 0.34 \
		or center.z >= maximum.z - (maximum.z - minimum.z) * 0.34
	var lower_half := center.y <= minimum.y + (maximum.y - minimum.y) * 0.50
	return thickness_ratio <= 0.72 and roundness <= 1.55 and near_side and near_end and lower_half


func animate_wheels(
	geometry: Dictionary,
	vehicle_linear_velocity: Vector3,
	steering_amount: float,
	delta: float
) -> void:
	if not bool(geometry.get("ok", false)):
		return
	var wheels: Array = geometry.get("wheel_bindings", [])
	if wheels.is_empty():
		return
	var axes: PackedInt32Array = geometry["canonical_axes"]
	var root_velocity := vehicle_linear_velocity
	var forward_speed := root_velocity[axes[2]]
	var bounds: Dictionary = geometry["canonical_bounds"]
	var canonical_min: Vector3 = bounds["minimum"]
	var canonical_max: Vector3 = bounds["maximum"]
	var front_z: float = (canonical_min.z + canonical_max.z) * 0.5
	var axle_axis := _axis_vector(axes[0])
	var up_axis := _axis_vector(axes[1])
	var normalized_steer := clampf(steering_amount, -1.0, 1.0) * 0.34
	for binding in wheels:
		if bool(binding.get("detached", false)):
			continue
		var instance: MeshInstance3D = binding["instance"]
		if not is_instance_valid(instance):
			continue
		var radius := maxf(float(binding["wheel_radius"]), 0.12)
		var spin := float(binding.get("spin_angle", 0.0)) - forward_speed / radius * delta
		binding["spin_angle"] = spin
		var center: Vector3 = binding["center_root"]
		var canonical_center: Vector3 = binding["canonical_center"]
		var steer := normalized_steer if canonical_center.z >= front_z else 0.0
		var rotation_basis := Basis(up_axis, steer) * Basis(axle_axis, spin)
		var around := Transform3D(rotation_basis, center - rotation_basis * center)
		var root_from_mesh: Transform3D = around * binding["root_from_mesh"]
		var parent_to_root: Transform3D = binding["parent_to_root"]
		instance.transform = parent_to_root.affine_inverse() * root_from_mesh


func detach_damaged_parts(
	geometry: Dictionary,
	buffers: Dictionary,
	vehicle_body: RigidBody3D
) -> int:
	if not bool(geometry.get("ok", false)) or not is_instance_valid(vehicle_body):
		return 0
	var nodes: PackedByteArray = buffers.get("nodes", PackedByteArray())
	var rest_nodes: PackedByteArray = buffers.get("rest_nodes", PackedByteArray())
	var beams: PackedByteArray = buffers.get("beams", PackedByteArray())
	var node_count := nodes.size() / 16
	var beam_count := beams.size() / 40
	if node_count < 1 or rest_nodes.size() < node_count * 16:
		return 0
	var detached_count := 0
	for binding in geometry["mesh_bindings"]:
		if bool(binding.get("detached", false)):
			continue
		var kind := str(binding.get("part_kind", "body"))
		if not ["wheel", "glass", "door", "panel", "bumper"].has(kind):
			continue

		var nearest_node := int(binding.get("attachment_node_index", -1))
		var attachment_beam := int(binding.get("attachment_beam_index", -1))
		var has_structural_attachment := (
			nearest_node >= 0 and nearest_node < node_count and
			attachment_beam >= 0 and attachment_beam < beam_count
		)
		if not has_structural_attachment:
			# Compatibility fallback for scenes without the new NexLang
			# attachment pass, such as isolated importer tests.
			var center: Vector3 = binding["canonical_center"]
			var nearest_distance := INF
			nearest_node = 0
			for node_index in range(node_count):
				var offset := node_index * 16
				var node_position := Vector3(
					rest_nodes.decode_float(offset),
					rest_nodes.decode_float(offset + 4),
					rest_nodes.decode_float(offset + 8)
				)
				var distance := node_position.distance_squared_to(center)
				if distance < nearest_distance:
					nearest_distance = distance
					nearest_node = node_index

		var node_offset := nearest_node * 16
		var current_position := Vector3(
			nodes.decode_float(node_offset),
			nodes.decode_float(node_offset + 4),
			nodes.decode_float(node_offset + 8)
		)
		var rest_position := Vector3(
			rest_nodes.decode_float(node_offset),
			rest_nodes.decode_float(node_offset + 4),
			rest_nodes.decode_float(node_offset + 8)
		)
		var displacement := current_position.distance_to(rest_position)
		var broken_attachment := false
		if has_structural_attachment:
			broken_attachment = beams.decode_u32(attachment_beam * 40 + 32) == 1
		else:
			for beam_index in range(beam_count):
				var beam_offset := beam_index * 40
				if beams.decode_u32(beam_offset + 32) != 1:
					continue
				var node_a := int(beams.decode_u32(beam_offset))
				var node_b := int(beams.decode_u32(beam_offset + 4))
				if node_a == nearest_node or node_b == nearest_node:
					broken_attachment = true
					break

		var threshold := 0.62
		match kind:
			"glass":
				threshold = 0.28
			"door":
				threshold = 0.46
			"bumper":
				threshold = 0.58
			"wheel":
				threshold = 0.78
		if not broken_attachment and displacement < threshold:
			continue

		var instance: MeshInstance3D = binding["instance"]
		if not is_instance_valid(instance):
			continue
		var world_parent := vehicle_body.get_parent()
		if world_parent == null:
			world_parent = vehicle_body.get_tree().current_scene
		if world_parent == null:
			continue
		var debris := RigidBody3D.new()
		debris.name = "DetachedVehiclePart_%s" % kind.capitalize()
		debris.mass = 2.0 if kind == "glass" else (14.0 if kind == "wheel" else 7.0)
		debris.continuous_cd = true
		debris.collision_layer = vehicle_body.collision_layer
		debris.collision_mask = vehicle_body.collision_mask
		world_parent.add_child(debris)
		debris.global_transform = instance.global_transform
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		var local_aabb := (binding["original_mesh"] as Mesh).get_aabb()
		shape.size = Vector3(
			maxf(local_aabb.size.x, 0.06),
			maxf(local_aabb.size.y, 0.06),
			maxf(local_aabb.size.z, 0.06)
		)
		collision.shape = shape
		collision.position = local_aabb.position + local_aabb.size * 0.5
		debris.add_child(collision)
		var center: Vector3 = binding["canonical_center"]
		var outward_canonical := (center - current_position).normalized()
		var outward_root := _from_canonical(outward_canonical, geometry["canonical_axes"])
		var outward_world := vehicle_body.global_transform.basis * outward_root
		# Preserve the parent body's point velocity at the part's release
		# position, including angular motion, then add a bounded separation kick.
		var release_offset := instance.global_position - vehicle_body.global_position
		var inherited_point_velocity := vehicle_body.linear_velocity + vehicle_body.angular_velocity.cross(release_offset)
		debris.linear_velocity = inherited_point_velocity + outward_world * minf(2.0 + displacement * 5.0, 10.0)
		debris.angular_velocity = vehicle_body.angular_velocity + Vector3(0.8, 1.1, 0.6) * (1.0 + displacement)
		instance.reparent(debris, true)
		binding["debris_body"] = debris
		binding["detached"] = true
		detached_count += 1
	return detached_count


func restore_detached_parts(geometry: Dictionary) -> int:
	if not bool(geometry.get("ok", false)):
		return 0
	var restored_count := 0
	for binding in geometry.get("mesh_bindings", []):
		if not bool(binding.get("detached", false)):
			continue
		var instance: MeshInstance3D = binding.get("instance")
		var original_parent: Node = binding.get("original_parent")
		if is_instance_valid(instance) and is_instance_valid(original_parent):
			instance.reparent(original_parent, false)
			instance.transform = binding.get("original_transform", Transform3D.IDENTITY)
		var debris: RigidBody3D = binding.get("debris_body")
		if is_instance_valid(debris):
			debris.queue_free()
		binding["debris_body"] = null
		binding["detached"] = false
		restored_count += 1
	return restored_count


func _axis_vector(axis_index: int) -> Vector3:
	var value := Vector3.ZERO
	value[axis_index] = 1.0
	return value


func _read_obj_material_library(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("OBJ material library could not be opened: " + path)
		return {}
	var materials: Dictionary = {}
	var current_name := ""
	var current_color := Color(0.8, 0.8, 0.8, 1.0)
	var current_alpha := 1.0
	var current_shininess := 32.0
	var current_texture_path := ""
	while not file.eof_reached():
		var raw_line := file.get_line()
		var comment_start := raw_line.find("#")
		if comment_start >= 0:
			raw_line = raw_line.substr(0, comment_start)
		var line := raw_line.strip_edges()
		if line.is_empty():
			continue
		var tokens := line.replace("\t", " ").split(" ", false)
		if tokens.is_empty():
			continue
		match tokens[0]:
			"newmtl":
				if not current_name.is_empty():
					materials[current_name] = {
						"color": Color(current_color.r, current_color.g, current_color.b, current_alpha),
						"alpha": current_alpha,
						"roughness": sqrt(2.0 / (current_shininess + 2.0)),
						"texture_path": current_texture_path
					}
				current_name = line.substr("newmtl".length()).strip_edges()
				current_color = Color(0.8, 0.8, 0.8, 1.0)
				current_alpha = 1.0
				current_shininess = 32.0
				current_texture_path = ""
			"map_Kd":
				var texture_name := line.substr("map_Kd".length()).strip_edges()
				if not texture_name.is_empty():
					current_texture_path = path.get_base_dir().path_join(texture_name)
			"Kd":
				if tokens.size() >= 4 and tokens[1].is_valid_float() and tokens[2].is_valid_float() and tokens[3].is_valid_float():
					current_color = Color(
						clampf(float(tokens[1]), 0.0, 1.0),
						clampf(float(tokens[2]), 0.0, 1.0),
						clampf(float(tokens[3]), 0.0, 1.0),
						current_alpha
					)
			"d":
				if tokens.size() >= 2 and tokens[1].is_valid_float():
					current_alpha = clampf(float(tokens[1]), 0.0, 1.0)
			"Tr":
				if tokens.size() >= 2 and tokens[1].is_valid_float():
					current_alpha = 1.0 - clampf(float(tokens[1]), 0.0, 1.0)
			"Ns":
				if tokens.size() >= 2 and tokens[1].is_valid_float():
					current_shininess = clampf(float(tokens[1]), 0.0, 1000.0)
	if not current_name.is_empty():
		materials[current_name] = {
			"color": Color(current_color.r, current_color.g, current_color.b, current_alpha),
			"alpha": current_alpha,
			"roughness": sqrt(2.0 / (current_shininess + 2.0)),
			"texture_path": current_texture_path
		}
	return materials
