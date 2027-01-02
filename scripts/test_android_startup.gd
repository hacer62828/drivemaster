extends SceneTree

func _initialize() -> void:
	call_deferred("_run_startup_test")


func _run_startup_test() -> void:
	var packed := load("res://main.tscn") as PackedScene
	if packed == null:
		_fail("main.tscn could not be loaded.")
		return

	var game := packed.instantiate()
	if game == null:
		_fail("main.tscn could not be instantiated.")
		return
	root.add_child(game)
	await process_frame
	await process_frame

	if not bool(game.get_meta("drivemaster_startup_ready", false)):
		_fail("The main scene did not finish its startup sequence.")
		return

	var layer := game.find_child("GameScreenLayer", true, false) as CanvasLayer
	var intro_root := game.find_child("IntroRoot", true, false) as Control
	var background := game.find_child("IntroBackground", true, false) as ColorRect
	var logo := game.find_child("IntroLogo", true, false) as Label
	var intro_text := game.find_child("IntroText", true, false) as Label
	var continue_button := game.find_child("ContinueButton", true, false) as Button
	if layer == null or intro_root == null or background == null or logo == null or intro_text == null or continue_button == null:
		_fail("The intro screen is missing one or more required UI nodes.")
		return
	if not intro_root.is_visible_in_tree() or not background.is_visible_in_tree() or not continue_button.is_visible_in_tree():
		_fail("The intro UI exists but is not visible in the scene tree.")
		return
	if logo.text != "DRIVEMASTER" or continue_button.text != "CONTINUE":
		_fail("The intro screen labels did not initialize correctly.")
		return

	var viewport_size := game.get_viewport().get_visible_rect().size
	var button_rect := continue_button.get_global_rect()
	if viewport_size.x < 320.0 or viewport_size.y < 240.0:
		_fail("The game viewport reported an invalid size: " + str(viewport_size))
		return
	if button_rect.size.x <= 0.0 or button_rect.size.y <= 0.0:
		_fail("The continue button has no layout size after two frames.")
		return
	if button_rect.position.x < -1.0 or button_rect.position.y < -1.0 or button_rect.end.x > viewport_size.x + 1.0 or button_rect.end.y > viewport_size.y + 1.0:
		_fail("The continue button is outside the visible viewport: " + str(button_rect) + " viewport=" + str(viewport_size))
		return

	# The built-in "mobile" feature tag is immutable on desktop CI hosts, so
	# explicitly exercise the exact safe-mode branch used by Android builds.
	game.call("_initialize_crash_engine_after_first_frame", true)
	const extension_path := "res://native/gdextension/drivemaster_crash_engine.gdextension"
	if GDExtensionManager.is_extension_loaded(extension_path):
		_fail("The experimental crash-engine GDExtension was loaded during mobile safe-mode startup.")
		return
	var bridge: Object = game.get("crash_engine_bridge")
	if bridge == null or str(bridge.get("engine_status")) != "MOBILE SAFE MODE — USING BUILT-IN VEHICLE DAMAGE":
		_fail("Mobile safe-mode startup attempted to use an unverified native crash-engine extension.")
		return

	print("DRIVEMASTER STARTUP VERIFIED: viewport=", viewport_size, " continue_button=", button_rect, " mobile_safe_mode=true")
	game.queue_free()
	quit(0)


func _fail(message: String) -> void:
	push_error("DRIVEMASTER STARTUP TEST FAILED: " + message)
	quit(1)
