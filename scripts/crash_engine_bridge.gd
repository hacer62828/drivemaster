extends RefCounted
class_name DriveMasterCrashEngineBridge

## Temporary contact adapter for the future Nexlang native crash engine.
## This script deliberately does not calculate damage or deform vehicles.
## It buffers collision telemetry until the Nexlang GDExtension is available.

const MAX_QUEUED_CONTACTS := 256
const EXPECTED_ABI_VERSION := 1

var queued_contacts: Array[Dictionary] = []
var engine_available := false
var engine_status := "NEXLANG ENGINE NOT BUILT"

func initialize() -> void:
	engine_available = ClassDB.class_exists("DriveMasterCrashEngine")
	if engine_available:
		engine_status = "NEXLANG ENGINE CLASS FOUND"
	else:
		engine_status = "NEXLANG ENGINE NOT BUILT — CONTACTS BUFFERED ONLY"

func submit_contact(
	vehicle_id: int,
	other_id: int,
	contact_point: Vector3,
	contact_normal: Vector3,
	relative_velocity: Vector3,
	simulation_time: float
) -> void:
	var event := {
		"vehicle_id": vehicle_id,
		"other_id": other_id,
		"point": contact_point,
		"normal": contact_normal.normalized(),
		"relative_velocity": relative_velocity,
		"relative_speed": relative_velocity.length(),
		"simulation_time": simulation_time
	}
	queued_contacts.append(event)
	if queued_contacts.size() > MAX_QUEUED_CONTACTS:
		queued_contacts.pop_front()
	# Future: forward event to the native Nexlang engine here.
	# Until the engine exists, this adapter intentionally performs no damage.

func get_status() -> String:
	return engine_status

func drain_contacts() -> Array[Dictionary]:
	var result := queued_contacts.duplicate()
	queued_contacts.clear()
	return result
