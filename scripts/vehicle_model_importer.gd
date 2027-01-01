extends RefCounted
class_name DriveMasterVehicleModelImporter

## Normalizes supported model formats to root-local vertex buffers that the
## NexLang auto-rig routine can process. Physics remains in the NexLang library.

const MAX_MODEL_VERTICES := 100000
const NODE_CAPACITY := 45
const BEAM_CAPACITY := 128
const VERTEX_MAP_STRIDE := 32
const SUPPORTED_EXTENSIONS := ["glb", "gltf", "obj", "fbx", "dae", "blend"]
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


func collect_vehicle_geometry(root: Node3D) -> Dictionary:
	if not is_instance_valid(root):
		return {"ok": false, "error": "A valid Node3D root is required."}

	var position_values := PackedFloat32Array()
	var bindings: Array[Dictionary] = []
	for child in root.get_children():
		_collect_node_geometry(child, child.transform, position_values, bindings)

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

			arrays[Mesh.ARRAY_VERTEX] = vertices
			rebuilt_mesh.add_surface_from_arrays(int(surface["primitive"]), arrays)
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
