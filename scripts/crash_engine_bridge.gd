extends RefCounted
class_name DriveMasterCrashEngineBridge

## Godot-side transport and diagnostics adapter for the Nexlang crash engine.
## This script does not calculate impact response, damage, deformation or detachment.

const EXTENSION_PATH := "res://native/gdextension/drivemaster_crash_engine.gdextension"
const MAX_QUEUED_CONTACTS := 256
const NORMAL_EPSILON_SQUARED := 0.000001

var queued_contacts: Array[Dictionary] = []
var engine_instance: Object
var engine_status := "NEXLANG ENGINE NOT BUILT — CONTACTS BUFFERED ONLY"
var next_contact_id: int = 1
var total_contacts_submitted: int = 0
var native_contacts_forwarded: int = 0
var contacts_dropped_from_queue: int = 0

func initialize() -> void:
	# Defence in depth: no caller can load the experimental native library on
	# mobile, even if a future startup path accidentally invokes initialize().
	if OS.has_feature("mobile"):
		engine_instance = null
		engine_status = "MOBILE SAFE MODE — USING BUILT-IN VEHICLE DAMAGE"
		return

	if not FileAccess.file_exists(EXTENSION_PATH):
		engine_instance = null
		engine_status = "NEXLANG ENGINE NOT BUILT — CONTACTS BUFFERED ONLY"
		return

	var load_status: int = GDExtensionManager.load_extension(EXTENSION_PATH)
	if load_status != GDExtensionManager.LOAD_STATUS_OK:
		engine_instance = null
		engine_status = "CRASH ENGINE EXTENSION FAILED TO LOAD"
		push_warning(engine_status)
		return

	if not ClassDB.class_exists("DriveMasterCrashEngine"):
		engine_instance = null
		engine_status = "EXTENSION LOADED WITHOUT DriveMasterCrashEngine CLASS"
		push_warning(engine_status)
		return

	var candidate: Object = ClassDB.instantiate("DriveMasterCrashEngine")
	if candidate == null or not candidate.has_method("submit_contact"):
		engine_instance = null
		engine_status = "CRASH ENGINE CLASS DOES NOT EXPOSE submit_contact"
		push_warning(engine_status)
		return

	engine_instance = candidate
	engine_status = "NEXLANG CRASH ENGINE LOADED"
	_forward_buffered_contacts()

func submit_contact(
	vehicle_id: int,
	other_id: int,
	contact_point: Vector3,
	contact_normal: Vector3,
	relative_velocity: Vector3,
	simulation_time: float,
	impulse_estimate: float = 0.0
) -> void:
	var normalized_normal := Vector3.ZERO
	if contact_normal.length_squared() > NORMAL_EPSILON_SQUARED:
		normalized_normal = contact_normal.normalized()

	var event := {
		"contact_id": next_contact_id,
		"vehicle_id": vehicle_id,
		"other_id": other_id,
		"point_local": contact_point,
		"normal_local": normalized_normal,
		"relative_velocity_local": relative_velocity,
		"relative_speed": relative_velocity.length(),
		"impulse_estimate": maxf(impulse_estimate, 0.0),
		"simulation_time": simulation_time
	}
	next_contact_id += 1
	total_contacts_submitted += 1
	queued_contacts.append(event)

	if queued_contacts.size() > MAX_QUEUED_CONTACTS:
		queued_contacts.pop_front()
		contacts_dropped_from_queue += 1

	if is_instance_valid(engine_instance):
		_forward_contact(event)

func _forward_contact(event: Dictionary) -> void:
	if not is_instance_valid(engine_instance) or not engine_instance.has_method("submit_contact"):
		return
	engine_instance.call(
		"submit_contact",
		event["contact_id"],
		event["vehicle_id"],
		event["other_id"],
		event["point_local"],
		event["normal_local"],
		event["relative_velocity_local"],
		event["simulation_time"],
		event["impulse_estimate"]
	)
	native_contacts_forwarded += 1

func _forward_buffered_contacts() -> void:
	if not is_instance_valid(engine_instance):
		return
	for event in queued_contacts:
		_forward_contact(event)

func get_status() -> String:
	return engine_status

func get_diagnostics() -> Dictionary:
	return {
		"status": engine_status,
		"native_loaded": is_instance_valid(engine_instance),
		"contacts_submitted": total_contacts_submitted,
		"contacts_forwarded": native_contacts_forwarded,
		"contacts_dropped_from_queue": contacts_dropped_from_queue,
		"queued_contacts": queued_contacts.size()
	}

func drain_contacts() -> Array[Dictionary]:
	var result := queued_contacts.duplicate(true)
	queued_contacts.clear()
	return result
