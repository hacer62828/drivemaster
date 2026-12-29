extends SceneTree

class FakeEngine:
	extends RefCounted
	var received: Array[Array] = []

	func submit_contact(
		contact_id: int,
		vehicle_id: int,
		other_id: int,
		point_local: Vector3,
		normal_local: Vector3,
		relative_velocity_local: Vector3,
		simulation_time: float,
		impulse_estimate: float
	) -> void:
		received.append([
			contact_id,
			vehicle_id,
			other_id,
			point_local,
			normal_local,
			relative_velocity_local,
			simulation_time,
			impulse_estimate
		])

const Bridge = preload("res://scripts/crash_engine_bridge.gd")

func _initialize() -> void:
	var bridge = Bridge.new()
	bridge.initialize()

	var fake := FakeEngine.new()
	bridge.engine_instance = fake

	for index in range(260):
		bridge.submit_contact(
			100 + index,
			200,
			Vector3(index, 1.0, 0.0),
			Vector3(0.0, 4.0, 0.0),
			Vector3(10.0, 0.0, 0.0),
			float(index) / 60.0,
			12.5
		)

	var contacts: Array[Dictionary] = bridge.drain_contacts()
	if contacts.size() != 256:
		_fail("Expected the contact queue to retain exactly 256 entries.")
		return
	if int(contacts[0]["contact_id"]) != 5:
		_fail("Oldest retained contact ID should be 5 after overflow.")
		return
	if int(contacts[0]["vehicle_id"]) != 104:
		_fail("Queue overflow did not discard the four oldest contacts.")
		return
	var retained_point: Vector3 = contacts[0]["point_local"]
	if not retained_point.is_equal_approx(Vector3(4.0, 1.0, 0.0)):
		_fail("Vehicle-local contact point was not retained correctly.")
		return
	var retained_normal: Vector3 = contacts[0]["normal_local"]
	if not retained_normal.is_equal_approx(Vector3.UP):
		_fail("Contact normals must be normalized before they are queued.")
		return
	var retained_velocity: Vector3 = contacts[0]["relative_velocity_local"]
	if not retained_velocity.is_equal_approx(Vector3(10.0, 0.0, 0.0)):
		_fail("Vehicle-local relative velocity was not retained correctly.")
		return
	if not is_equal_approx(float(contacts[0]["impulse_estimate"]), 12.5):
		_fail("Contact impulse estimate was not retained.")
		return
	if int(bridge.get_diagnostics()["contacts_dropped_from_queue"]) != 4:
		_fail("Dropped-contact diagnostics are incorrect.")
		return
	if fake.received.size() != 260:
		_fail("Native forwarding did not deliver every submitted contact.")
		return
	var first_forwarded: Array = fake.received[0]
	if int(first_forwarded[0]) != 1 or int(first_forwarded[1]) != 100:
		_fail("Forwarded contact argument order or IDs are incorrect.")
		return
	var first_forwarded_point: Vector3 = first_forwarded[3]
	if not first_forwarded_point.is_equal_approx(Vector3(0.0, 1.0, 0.0)):
		_fail("Forwarded contact point was not passed in the correct argument slot.")
		return
	if not is_equal_approx(float(first_forwarded[7]), 12.5):
		_fail("Forwarded impulse estimate was not passed in the correct argument slot.")
		return
	var diagnostics := bridge.get_diagnostics()
	if int(diagnostics["contacts_forwarded"]) != 260:
		_fail("Native-forwarded contact counter is incorrect.")
		return
	if not bridge.drain_contacts().is_empty():
		_fail("drain_contacts() must empty the diagnostic queue.")
		return

	print("Crash engine bridge contract tests passed.")
	quit(0)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
