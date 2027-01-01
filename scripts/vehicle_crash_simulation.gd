extends Node3D
class_name DriveMasterVehicleCrashSimulation

## Generic vehicle component. The solver and auto-rig logic live in NexLang;
## this GDScript class only manages model buffers and fixed-step orchestration.

const Importer = preload("res://scripts/vehicle_model_importer.gd")
const FIXED_STEP := 1.0 / 60.0
const MAX_CATCH_UP_STEPS := 4
const NODE_COUNT := 67
const BEAM_COUNT := 190
const CONTACT_STRIDE := 44
const MAX_CONTACTS_PER_STEP := 256
const INTERNAL_GRAVITY := Vector3.ZERO

var _importer = Importer.new()
var _native_engine: Object
var _vehicle_root: Node3D
var _geometry: Dictionary = {}
var _buffers: Dictionary = {}
var _velocities := PackedByteArray()
var _pending_contacts := PackedByteArray()
var _wheel_colliders: Array[CollisionShape3D] = []
var _wheel_contact_radius := 0.34
var _accumulator := 0.0
var _steering_input := 0.0
var _detached_parts := 0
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

	_buffers = {
		"ok": true,
		"nodes": rig["nodes"],
		"beams": rig["beams"],
		"vertex_map": rig["vertex_map"],
		"summary": rig["summary"],
		"rest_nodes": rig["nodes"].duplicate(),
		"vertex_count": int(_geometry["vertex_count"])
	}
	_velocities.resize(NODE_COUNT * 12)
	_pending_contacts.clear()
	_accumulator = 0.0
	_create_wheel_contact_shapes()
	_sync_wheel_contact_shapes()
	_ready_for_simulation = true
	return {
		"ok": true,
		"node_count": int(rig["node_count"]),
		"beam_count": int(rig["beam_count"]),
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
		NODE_COUNT,
		_buffers["beams"],
		BEAM_COUNT,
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
	if not _importer.apply_deformation(_geometry, _buffers):
		push_warning("DriveMaster could not apply the NexLang vertex deformation map.")
		return false
	return true


func _create_wheel_contact_shapes() -> void:
	for collider in _wheel_colliders:
		if is_instance_valid(collider):
			collider.queue_free()
	_wheel_colliders.clear()
	if not (_vehicle_root is RigidBody3D):
		return

	var bounds: Dictionary = _geometry.get("canonical_bounds", {})
	var minimum: Vector3 = bounds.get("minimum", Vector3.ZERO)
	var maximum: Vector3 = bounds.get("maximum", Vector3.ONE)
	var extents := maximum - minimum
	_wheel_contact_radius = clampf(minf(extents.y * 0.30, minf(extents.x * 0.22, extents.z * 0.14)), 0.20, 0.52)

	for wheel_index in range(4):
		var collider := CollisionShape3D.new()
		collider.name = "DriveMasterWheelContact_%d" % wheel_index
		var sphere := SphereShape3D.new()
		sphere.radius = _wheel_contact_radius
		collider.shape = sphere
		_vehicle_root.add_child(collider)
		_wheel_colliders.append(collider)


func _sync_wheel_contact_shapes() -> void:
	if _wheel_colliders.size() != 4 or _buffers.is_empty():
		return
	var nodes: PackedByteArray = _buffers.get("nodes", PackedByteArray())
	if nodes.size() < 67 * 16:
		return
	for wheel_index in range(4):
		var node_index := 63 + wheel_index
		var offset := node_index * 16
		var canonical_position := Vector3(
			nodes.decode_float(offset),
			nodes.decode_float(offset + 4),
			nodes.decode_float(offset + 8)
		)
		_wheel_colliders[wheel_index].position = _from_canonical(
			canonical_position, _geometry["canonical_axes"]
		)


func reset_simulation() -> void:
	if not _ready_for_simulation:
		return
	_buffers["nodes"] = _buffers["rest_nodes"].duplicate()
	_velocities.fill(0)
	_pending_contacts.clear()
	_accumulator = 0.0
	_importer.apply_deformation(_geometry, _buffers)


func get_simulation_state() -> Dictionary:
	return {
		"ready": _ready_for_simulation,
		"node_count": NODE_COUNT if _ready_for_simulation else 0,
		"beam_count": BEAM_COUNT if _ready_for_simulation else 0,
		"vertex_count": int(_geometry.get("vertex_count", 0)),
		"wheel_count": (_geometry.get("wheel_bindings", []) as Array).size(),
		"detached_part_count": _detached_parts,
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
