extends SceneTree

const Bridge = preload("res://scripts/crash_engine_bridge.gd")

func _initialize() -> void:
	var bridge = Bridge.new()
	bridge.initialize()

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
	var retained_normal: Vector3 = contacts[0]["normal_local"]
	if not retained_normal.is_equal_approx(Vector3.UP):
		_fail("Contact normals must be normalized before they are queued.")
		return
	if not is_equal_approx(float(contacts[0]["impulse_estimate"]), 12.5):
		_fail("Contact impulse estimate was not retained.")
		return
	if int(bridge.get_diagnostics()["contacts_dropped_from_queue"]) != 4:
		_fail("Dropped-contact diagnostics are incorrect.")
		return
	if not bridge.drain_contacts().is_empty():
		_fail("drain_contacts() must empty the diagnostic queue.")
		return

	print("Crash engine bridge contract tests passed.")
	quit(0)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
