extends RefCounted
class_name DriveMasterCrashEngineBridge

## Godot-side adapter for the future Nexlang native crash engine.
## No damage or deformation is calculated in this GDScript adapter.

const EXTENSION_PATH := "res://bin/drivemaster_crash_engine.gdextension"
const MAX_QUEUED_CONTACTS := 256

var queued_contacts: Array[Dictionary] = []
var engine_instance: Object
var engine_status := "NEXLANG ENGINE NOT BUILT — CONTACTS BUFFERED ONLY"

func initialize() -> void:
	if FileAccess.file_exists(EXTENSION_PATH):
		var load_status = GDExtensionManager.load_extension(EXTENSION_PATH)
		if load_status == GDExtensionManager.LOAD_STATUS_OK and ClassDB.class_exists("DriveMasterCrashEngine"):
			engine_instance = ClassDB.instantiate("DriveMasterCrashEngine")
			engine_status = "NEXLANG CRASH ENGINE LOADED"
			return
		engine_status = "CRASH ENGINE EXTENSION FOUND BUT FAILED TO LOAD"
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

	if is_instance_valid(engine_instance):
		engine_instance.call(
			"submit_contact",
			vehicle_id,
			other_id,
			contact_point,
			contact_normal.normalized(),
			relative_velocity,
			simulation_time
		)

func get_status() -> String:
	return engine_status

func drain_contacts() -> Array[Dictionary]:
	var result := queued_contacts.duplicate()
	queued_contacts.clear()
	return result
