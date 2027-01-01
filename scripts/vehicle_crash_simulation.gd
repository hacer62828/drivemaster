extends Node3D
class_name DriveMasterVehicleCrashSimulation

## Generic vehicle component. The solver and auto-rig logic live in NexLang;
## this GDScript class only manages model buffers and fixed-step orchestration.

const Importer = preload("res://scripts/vehicle_model_importer.gd")
const FIXED_STEP := 1.0 / 60.0
const MAX_CATCH_UP_STEPS := 4
const BASE_NODE_COUNT := 67
const BASE_BEAM_COUNT := 192
const CONTACT_STRIDE := 44
const MAX_CONTACTS_PER_STEP := 256
const INTERNAL_GRAVITY := Vector3.ZERO

var _importer = Importer.new()
var _native_engine: Object
var _vehicle_root: Node3D
var _node_count := BASE_NODE_COUNT
var _beam_count := BASE_BEAM_COUNT
var _geometry: Dictionary = {}
var _buffers: Dictionary = {}
var _velocities := PackedByteArray()
var _pending_contacts := PackedByteArray()
var _wheel_colliders: Array[CollisionShape3D] = []
var _hull_colliders: Array[CollisionShape3D] = []
var _wheel_contact_radius := 0.34
var _accumulator := 0.0
var _steering_input := 0.0
var _detached_parts := 0
var _deduplicated_contact_count := 0
var _ready_for_simulation := false


func initialize_from_model(path: String) -> Dictionary:
	var imported: Dictionary = _importer.load_vehicle_model(path)
	if not imported.get("ok", false):
		return imported
	var root: Node3D = imported["root"]
	var result := initialize_for_vehicle(root)
	if not result.get("ok", false):
		root.free()
		return result
	_vehicle_root = root
	add_child(root)
	result["root"] = root
	return result


func initialize_for_vehicle(vehicle_root: Node3D) -> Dictionary:
	_ready_for_simulation = false
	if not is_instance_valid(vehicle_root):
		return {"ok": false, "error": "A valid vehicle Node3D is required."}
	if not ClassDB.class_exists("DriveMasterCrashEngine"):
		return {
			"ok": false,
			"error": "The native DriveMaster crash-engine GDExtension is not loaded."
		}

	_native_engine = ClassDB.instantiate("DriveMasterCrashEngine")
	if _native_engine == null or int(_native_engine.call("abi_version")) != 1:
		_native_engine = null
		return {"ok": false, "error": "The NexLang native engine ABI is unavailable."}

	_vehicle_root = vehicle_root
	_geometry = _importer.collect_vehicle_geometry(vehicle_root)
	if not _geometry.get("ok", false):
		return _geometry

	var rig: Dictionary = _native_engine.call(
		"auto_rig_f32",
		_geometry["vertex_bytes"],
		int(_geometry["vertex_count"])
	)
	if int(rig.get("status", -1)) != 0:
		return {
			"ok": false,
			"error": str(rig.get("error", "NexLang auto-rig failed."))
		}

	var nodes: PackedByteArray = rig["nodes"]
	var beams: PackedByteArray = rig["beams"]
	_node_count = int(rig.get("node_count", BASE_NODE_COUNT))
	_beam_count = int(rig.get("beam_count", BASE_BEAM_COUNT))

	# If the imported asset exposes four wheel meshes, use their actual centers
	# to fit the NexLang wheel hubs and rebuild suspension/anti-roll rest lengths.
	var detected_wheel_centers := _build_detected_wheel_center_buffer()
	if not detected_wheel_centers.is_empty():
		var fitted: Dictionary = _native_engine.call(
			"fit_wheel_hubs_f32", nodes, beams, detected_wheel_centers
		)
		if int(fitted.get("status", -1)) != 4:
			return {
				"ok": false,
				"error": str(fitted.get("error", "NexLang wheel geometry fitting failed."))
			}
		nodes = fitted["nodes"]
		beams = fitted["beams"]

	var deformable_part_count := int(_geometry.get("deformable_part_count", 0))
	if deformable_part_count > 0:
		var attached: Dictionary = _native_engine.call(
			"attach_parts_f32",
			nodes,
			_node_count,
			beams,
			_beam_count,
			_geometry["part_centers"],
			_geometry["part_profiles"]
		)
		if int(attached.get("status", -1)) < 0:
			return {
				"ok": false,
				"error": str(attached.get("error", "NexLang part attachment generation failed."))
			}
		nodes = attached["nodes"]
		beams = attached["beams"]
		_node_count = int(attached["node_count"])
		_beam_count = int(attached["beam_count"])
		var vertex_map: PackedByteArray = rig["vertex_map"]
		for binding in _geometry["deformable_part_bindings"]:
			var part_index := int(binding["part_index"])
			var attachment_node_index := BASE_NODE_COUNT + part_index
			binding["attachment_node_index"] = attachment_node_index
			binding["attachment_beam_index"] = BASE_BEAM_COUNT + part_index
			# Every vertex in a separately classified wheel/panel assembly
			# follows its own structural anchor instead of being blended into
			# the main chassis lattice.
			for surface in binding["surfaces"]:
				var vertex_start := int(surface["vertex_start"])
				var part_vertices: PackedVector3Array = surface["original_vertices"]
				for local_vertex_index in range(part_vertices.size()):
					var map_offset := (vertex_start + local_vertex_index) * 32
					vertex_map.encode_u32(map_offset, attachment_node_index)
					vertex_map.encode_u32(map_offset + 4, 0)
					vertex_map.encode_u32(map_offset + 8, 0)
					vertex_map.encode_u32(map_offset + 12, 0)
					vertex_map.encode_float(map_offset + 16, 1.0)
					vertex_map.encode_float(map_offset + 20, 0.0)
					vertex_map.encode_float(map_offset + 24, 0.0)
					vertex_map.encode_float(map_offset + 28, 0.0)
		rig["vertex_map"] = vertex_map

	_buffers = {
		"ok": true,
		"nodes": nodes,
		"beams": beams,
		"vertex_map": rig["vertex_map"],
		"node_count": _node_count,
		"summary": rig["summary"],
		"rest_nodes": nodes.duplicate(),
		"rest_beams": beams.duplicate(),
		"vertex_count": int(_geometry["vertex_count"]),
		"part_count": deformable_part_count
	}
	_velocities.resize(_node_count * 12)
	_pending_contacts.clear()
	_accumulator = 0.0
	_create_wheel_contact_shapes()
	_sync_wheel_contact_shapes()
	_sync_chassis_collision()
	_ready_for_simulation = true
	return {
		"ok": true,
		"node_count": _node_count,
		"beam_count": _beam_count,
		"vertex_count": int(_geometry["vertex_count"])
	}


## The collision/vehicle adapter calls this with a contact in world space.
## Values are converted to vehicle-local, canonical axes before packing.
func submit_contact(
	world_point: Vector3,
	world_normal: Vector3,
	world_relative_velocity: Vector3,
	impulse: float,
	radius: float
) -> bool:
	if not _ready_for_simulation or not is_instance_valid(_vehicle_root):
		return false
	var inverse_basis := _vehicle_root.global_transform.basis.inverse()
	var local_point := _vehicle_root.to_local(world_point)
	var local_normal := (inverse_basis * world_normal).normalized()
	var local_relative_velocity := inverse_basis * world_relative_velocity
	return submit_local_contact(local_point, local_normal, local_relative_velocity, impulse, radius)


## The vehicle contact callback already has a body-local contact, so it can
## bypass an unnecessary world-to-local round trip.
func submit_local_contact(
	local_point: Vector3,
	local_normal: Vector3,
	local_relative_velocity: Vector3,
	impulse: float,
	radius: float
) -> bool:
	if not _ready_for_simulation:
		return false
	if _pending_contacts.size() >= MAX_CONTACTS_PER_STEP * CONTACT_STRIDE:
		return false
	if impulse < 0.0 or radius <= 0.000001 or local_normal.length_squared() <= 0.000001:
		return false

	var axes: PackedInt32Array = _geometry["canonical_axes"]
	var point := _to_canonical(local_point, axes)
	var normal := _to_canonical(local_normal, axes).normalized()
	var relative_velocity := _to_canonical(local_relative_velocity, axes)
	var existing_offset := 0
	while existing_offset < _pending_contacts.size():
		var existing_point := Vector3(
			_pending_contacts.decode_float(existing_offset),
			_pending_contacts.decode_float(existing_offset + 4),
			_pending_contacts.decode_float(existing_offset + 8)
		)
		var existing_normal := Vector3(
			_pending_contacts.decode_float(existing_offset + 12),
			_pending_contacts.decode_float(existing_offset + 16),
			_pending_contacts.decode_float(existing_offset + 20)
		)
		if existing_point.distance_squared_to(point) <= 0.01 and existing_normal.dot(normal) >= 0.95:
			var existing_velocity := Vector3(
				_pending_contacts.decode_float(existing_offset + 24),
				_pending_contacts.decode_float(existing_offset + 28),
				_pending_contacts.decode_float(existing_offset + 32)
			)
			_pending_contacts.encode_float(existing_offset + 36, maxf(
				_pending_contacts.decode_float(existing_offset + 36), impulse
			))
			_pending_contacts.encode_float(existing_offset + 40, maxf(
				_pending_contacts.decode_float(existing_offset + 40), radius
			))
			if relative_velocity.length_squared() > existing_velocity.length_squared():
				_pending_contacts.encode_float(existing_offset + 24, relative_velocity.x)
				_pending_contacts.encode_float(existing_offset + 28, relative_velocity.y)
				_pending_contacts.encode_float(existing_offset + 32, relative_velocity.z)
			_deduplicated_contact_count += 1
			return true
		existing_offset += CONTACT_STRIDE

	if _pending_contacts.size() >= MAX_CONTACTS_PER_STEP * CONTACT_STRIDE:
		return false
	var offset := _pending_contacts.size()
	_pending_contacts.resize(offset + CONTACT_STRIDE)
	var values := [
		point.x, point.y, point.z,
		normal.x, normal.y, normal.z,
		relative_velocity.x, relative_velocity.y, relative_velocity.z,
		impulse, radius
	]
	for index in range(values.size()):
		_pending_contacts.encode_float(offset + index * 4, float(values[index]))
	return true


func set_steering_input(value: float) -> void:
	_steering_input = clampf(value, -1.0, 1.0)


func _physics_process(delta: float) -> void:
	if not _ready_for_simulation or _native_engine == null:
		return
	if _vehicle_root is RigidBody3D:
		var vehicle_body := _vehicle_root as RigidBody3D
		var root_velocity := vehicle_body.global_transform.basis.inverse() * vehicle_body.linear_velocity
		_importer.animate_wheels(_geometry, root_velocity, _steering_input, delta)
	_accumulator += minf(delta, FIXED_STEP * MAX_CATCH_UP_STEPS)
	var step_count := 0
	while _accumulator >= FIXED_STEP and step_count < MAX_CATCH_UP_STEPS:
		if not _run_fixed_step():
			_ready_for_simulation = false
			return
		_accumulator -= FIXED_STEP
		step_count += 1


func _run_fixed_step() -> bool:
	var contact_count := _pending_contacts.size() / CONTACT_STRIDE
	# The parent RigidBody3D already integrates world gravity. Deformation nodes
	# use body-local coordinates, so a second gravity integration would make the
	# visible body sag away from its rigid-body transform even without a hit.
	var local_gravity := INTERNAL_GRAVITY
	var step: Dictionary = _native_engine.call(
		"step_world_f32",
		_buffers["nodes"],
		_velocities,
		_node_count,
		_buffers["beams"],
		_beam_count,
		_pending_contacts,
		contact_count,
		FIXED_STEP,
		6,
		local_gravity
	)
	if int(step.get("status", -1)) < 0:
		push_warning("DriveMaster NexLang world step failed: " + str(step.get("error", step["status"])))
		return false

	_buffers["nodes"] = step["nodes"]
	_buffers["beams"] = step["beams"]
	_velocities = step["velocities"]
	_pending_contacts.clear()
	_detached_parts += _importer.detach_damaged_parts(_geometry, _buffers, _vehicle_root)
	_sync_wheel_contact_shapes()
	_sync_chassis_collision()
	if not _importer.apply_deformation(_geometry, _buffers):
		push_warning("DriveMaster could not apply the NexLang vertex deformation map.")
		return false
	return true


func _build_detected_wheel_center_buffer() -> PackedByteArray:
	var wheels: Array = _geometry.get("wheel_bindings", [])
	if wheels.size() != 4:
		return PackedByteArray()
	var ordered := wheels.duplicate()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ac: Vector3 = a["canonical_center"]
		var bc: Vector3 = b["canonical_center"]
		if not is_equal_approx(ac.z, bc.z):
			return ac.z > bc.z
		return ac.x < bc.x
	)
	var centers := PackedByteArray()
	centers.resize(4 * 12)
	for index in range(4):
		var center: Vector3 = ordered[index]["canonical_center"]
		centers.encode_float(index * 12, center.x)
		centers.encode_float(index * 12 + 4, center.y)
		centers.encode_float(index * 12 + 8, center.z)
	return centers


func _create_wheel_contact_shapes() -> void:
	for collider in _wheel_colliders:
		if is_instance_valid(collider):
			collider.queue_free()
	_wheel_colliders.clear()
	if not (_vehicle_root is RigidBody3D):
		return
	if (_geometry.get("wheel_bindings", []) as Array).size() != 4:
		return

	var bounds: Dictionary = _geometry.get("canonical_bounds", {})
	var minimum: Vector3 = bounds.get("minimum", Vector3.ZERO)
	var maximum: Vector3 = bounds.get("maximum", Vector3.ONE)
	var extents := maximum - minimum
	_wheel_contact_radius = clampf(minf(extents.y * 0.30, minf(extents.x * 0.22, extents.z * 0.14)), 0.20, 0.52)

	var detected_wheels: Array = _geometry.get("wheel_bindings", []).duplicate()
	detected_wheels.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ac: Vector3 = a["canonical_center"]
		var bc: Vector3 = b["canonical_center"]
		if not is_equal_approx(ac.z, bc.z):
			return ac.z > bc.z
		return ac.x < bc.x
	)
	for wheel_index in range(4):
		var collider := CollisionShape3D.new()
		collider.name = "DriveMasterWheelContact_%d" % wheel_index
		var sphere := SphereShape3D.new()
		if detected_wheels.size() == 4:
			sphere.radius = clampf(float(detected_wheels[wheel_index].get("wheel_radius", _wheel_contact_radius)), 0.15, 0.80)
		else:
			sphere.radius = _wheel_contact_radius
		collider.shape = sphere
		_vehicle_root.add_child(collider)
		_wheel_colliders.append(collider)


func _sync_wheel_contact_shapes() -> void:
	if _wheel_colliders.size() != 4 or _buffers.is_empty():
		return
	var wheels: Array = _geometry.get("wheel_bindings", []).duplicate()
	if wheels.size() != 4:
		return
	wheels.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ac: Vector3 = a["canonical_center"]
		var bc: Vector3 = b["canonical_center"]
		if not is_equal_approx(ac.z, bc.z):
			return ac.z > bc.z
		return ac.x < bc.x
	)
	var nodes: PackedByteArray = _buffers.get("nodes", PackedByteArray())
	if nodes.size() < _node_count * 16:
		return
	for wheel_index in range(4):
		var binding: Dictionary = wheels[wheel_index]
		var collider := _wheel_colliders[wheel_index]
		if bool(binding.get("detached", false)):
			collider.disabled = true
			continue
		collider.disabled = false
		var node_index := 63 + wheel_index
		var offset := node_index * 16
		var canonical_position := Vector3(
			nodes.decode_float(offset), nodes.decode_float(offset + 4), nodes.decode_float(offset + 8)
		)
		collider.position = _from_canonical(canonical_position, _geometry["canonical_axes"])


func _sync_chassis_collision() -> void:
	if not is_instance_valid(_vehicle_root):
		return
	var collision_variant: Variant = _vehicle_root.get_meta("chassis_collision", null)
	if not (collision_variant is CollisionShape3D):
		return
	var collision := collision_variant as CollisionShape3D
	if not (collision.shape is BoxShape3D):
		return
	var nodes: PackedByteArray = _buffers.get("nodes", PackedByteArray())
	if nodes.size() < BASE_NODE_COUNT * 16:
		return

	# Keep the original box as a disabled compatibility/fallback shape. Six
	# overlapping segment boxes follow the structural lattice and provide a
	# deforming collision approximation rather than one rigid AABB.
	if _hull_colliders.size() != 6:
		for old_segment in _hull_colliders:
			if is_instance_valid(old_segment):
				old_segment.queue_free()
		_hull_colliders.clear()
		for segment_index in range(6):
			var segment := CollisionShape3D.new()
			segment.name = "DriveMasterDeformableHullSegment_%d" % segment_index
			var segment_shape := BoxShape3D.new()
			segment.shape = segment_shape
			_vehicle_root.add_child(segment)
			_hull_colliders.append(segment)
	collision.disabled = true

	var all_minimum := Vector3(INF, INF, INF)
	var all_maximum := Vector3(-INF, -INF, -INF)
	var axes: PackedInt32Array = _geometry["canonical_axes"]
	for station in range(6):
		var minimum := Vector3(INF, INF, INF)
		var maximum := Vector3(-INF, -INF, -INF)
		for local_node in range(18):
			var node_index := station * 9 + local_node
			var offset := node_index * 16
			var point := Vector3(
				nodes.decode_float(offset),
				nodes.decode_float(offset + 4),
				nodes.decode_float(offset + 8)
			)
			minimum = minimum.min(point)
			maximum = maximum.max(point)
		all_minimum = all_minimum.min(minimum)
		all_maximum = all_maximum.max(maximum)

		var canonical_extents := maximum - minimum
		var canonical_center := (minimum + maximum) * 0.5
		var root_extents := _from_canonical(canonical_extents, axes)
		var root_center := _from_canonical(canonical_center, axes)
		var segment_box := _hull_colliders[station].shape as BoxShape3D
		segment_box.size = Vector3(
			maxf(root_extents.x + 0.04, 0.12),
			maxf(root_extents.y + 0.04, 0.12),
			maxf(root_extents.z + 0.08, 0.12)
		)
		_hull_colliders[station].position = root_center

	# Preserve a useful full-body measurement on the legacy shape metadata.
	var total_extents := _from_canonical(all_maximum - all_minimum, axes)
	var total_center := _from_canonical((all_minimum + all_maximum) * 0.5, axes)
	var legacy_box := collision.shape as BoxShape3D
	legacy_box.size = Vector3(
		maxf(total_extents.x + 0.10, 0.20),
		maxf(total_extents.y + 0.10, 0.20),
		maxf(total_extents.z + 0.10, 0.20)
	)
	collision.position = total_center


func reset_simulation() -> void:
	if not _ready_for_simulation:
		return
	_importer.restore_detached_parts(_geometry)
	_buffers["nodes"] = _buffers["rest_nodes"].duplicate()
	_buffers["beams"] = _buffers["rest_beams"].duplicate()
	_velocities.fill(0)
	_pending_contacts.clear()
	_accumulator = 0.0
	_detached_parts = 0
	_deduplicated_contact_count = 0
	_sync_wheel_contact_shapes()
	_sync_chassis_collision()
	_importer.apply_deformation(_geometry, _buffers)


func get_simulation_state() -> Dictionary:
	return {
		"ready": _ready_for_simulation,
		"node_count": _node_count if _ready_for_simulation else 0,
		"beam_count": _beam_count if _ready_for_simulation else 0,
		"vertex_count": int(_geometry.get("vertex_count", 0)),
		"deformable_part_count": int(_geometry.get("deformable_part_count", 0)),
		"wheel_count": (_geometry.get("wheel_bindings", []) as Array).size(),
		"detached_part_count": _detached_parts,
		"deduplicated_contact_count": _deduplicated_contact_count,
		"part_counts": _geometry.get("part_counts", {}),
		"pending_contact_count": _pending_contacts.size() / CONTACT_STRIDE
	}


func _to_canonical(value: Vector3, axes: PackedInt32Array) -> Vector3:
	return Vector3(value[axes[0]], value[axes[1]], value[axes[2]])

func _from_canonical(value: Vector3, axes: PackedInt32Array) -> Vector3:
	var root_components := [0.0, 0.0, 0.0]
	root_components[axes[0]] = value.x
	root_components[axes[1]] = value.y
	root_components[axes[2]] = value.z
	return Vector3(root_components[0], root_components[1], root_components[2])
