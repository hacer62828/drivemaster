extends Node3D

const ARENA_SIZE := 74.0
const MAX_SPEED := 34.0
const ACCELERATION := 25.0
const STEER_RATE := 2.85
const STEER_ACCEL := 11.5
const AI_STEER_RATE := 2.05
const AI_STEER_ACCEL := 8.5
const CAR_CATALOG = [
	{"name":"Cinder 1.6","tier":"TIER 1 / STARTER","class":"ECONOMY HATCH","paint":Color(0.22,0.48,0.62),"width":1.82,"length":3.48,"cabin_width":1.48,"cabin_length":1.54,"cabin_height":0.54,"max_speed":28.0,"acceleration":19.0,"handling":2.35,"durability":430.0,"mass":1120.0},
	{"name":"Rook RS","price":10000,"tier":"TIER 2 / STREET","class":"TUNER COUPE","paint":Color(0.80,0.80,0.77),"width":1.88,"length":3.78,"cabin_width":1.48,"cabin_length":1.48,"cabin_height":0.52,"max_speed":32.0,"acceleration":22.0,"handling":2.55,"durability":420.0,"mass":1240.0},
	{"name":"Bastion V8","price":15000,"tier":"TIER 3 / PERFORMANCE","class":"MUSCLE COUPE","paint":Color(0.76,0.28,0.075),"width":2.02,"length":4.16,"cabin_width":1.56,"cabin_length":1.62,"cabin_height":0.58,"max_speed":35.0,"acceleration":25.0,"handling":2.25,"durability":510.0,"mass":1580.0},
	{"name":"Vanta S","price":22000,"tier":"TIER 4 / SUPERCAR","class":"MID-ENGINE EXOTIC","paint":Color(0.08,0.44,0.32),"width":1.98,"length":4.18,"cabin_width":1.42,"cabin_length":1.42,"cabin_height":0.43,"max_speed":38.0,"acceleration":28.0,"handling":2.9,"durability":390.0,"mass":1360.0},
	{"name":"Aurex R","price":30000,"tier":"TIER 5 / TRACK","class":"AERODYNAMIC SUPERCAR","paint":Color(0.78,0.70,0.12),"width":2.00,"length":4.30,"cabin_width":1.40,"cabin_length":1.48,"cabin_height":0.42,"max_speed":41.0,"acceleration":30.0,"handling":3.05,"durability":380.0,"mass":1320.0},
	{"name":"Nyx W16","price":50000,"tier":"TIER 6 / HYPER","class":"HYPER GT","paint":Color(0.24,0.22,0.34),"width":2.04,"length":4.48,"cabin_width":1.46,"cabin_length":1.56,"cabin_height":0.45,"max_speed":44.0,"acceleration":32.0,"handling":2.8,"durability":410.0,"mass":1490.0},
	{"name":"Kestrel GT","price":12000,"tier":"TIER 2 / SPORT","class":"GRAND TOURER","paint":Color(0.12,0.24,0.42),"width":1.94,"length":4.42,"cabin_width":1.52,"cabin_length":1.72,"cabin_height":0.53,"max_speed":34.0,"acceleration":23.0,"handling":2.6,"durability":450.0,"mass":1450.0},
	{"name":"Bravura XR","price":18000,"tier":"TIER 3 / SPORT","class":"SPORT SEDAN","paint":Color(0.58,0.08,0.09),"width":1.96,"length":4.62,"cabin_width":1.58,"cabin_length":1.92,"cabin_height":0.58,"max_speed":36.0,"acceleration":24.0,"handling":2.45,"durability":490.0,"mass":1540.0},
	{"name":"Solstice R","price":26000,"tier":"TIER 4 / TRACK","class":"LIGHTWEIGHT ROADSTER","paint":Color(0.78,0.78,0.73),"width":1.88,"length":4.02,"cabin_width":1.42,"cabin_length":1.34,"cabin_height":0.38,"max_speed":39.0,"acceleration":29.0,"handling":3.15,"durability":390.0,"mass":1180.0},
	{"name":"Morrow X","price":14000,"tier":"TIER 1 / UTILITY","class":"OFF-ROAD PICKUP","paint":Color(0.34,0.38,0.30),"width":2.02,"length":4.92,"cabin_width":1.56,"cabin_length":1.66,"cabin_height":0.66,"max_speed":30.0,"acceleration":20.0,"handling":2.0,"durability":590.0,"mass":1850.0},
	{"name":"Talon R","price":38000,"tier":"TIER 5 / EXOTIC","class":"TRACK SUPERCAR","paint":Color(0.92,0.31,0.045),"width":2.02,"length":4.36,"cabin_width":1.42,"cabin_length":1.44,"cabin_height":0.41,"max_speed":42.0,"acceleration":31.0,"handling":3.2,"durability":390.0,"mass":1310.0},
	{"name":"Tempest V12","price":45000,"tier":"TIER 6 / HYPER","class":"HYPERSPORT COUPE","paint":Color(0.08,0.10,0.13),"width":2.06,"length":4.58,"cabin_width":1.45,"cabin_length":1.55,"cabin_height":0.43,"max_speed":46.0,"acceleration":34.0,"handling":3.0,"durability":420.0,"mass":1470.0}
]

var player: RigidBody3D
var walker: CharacterBody3D
var walking_mode := false
var walk_axis := Vector2.ZERO
var opponents: Array[RigidBody3D] = []
var touch_points: Dictionary = {}
var touch_accel := false
var touch_reverse := false
var steer_axis := 0.0
var health := 100.0
var hits := 0
var elapsed := 0.0
var hud: Label
var speed_label: Label
var health_label: Label
var count_label: Label
var camera_rig: Node3D
var chase_camera: Camera3D
var interior_camera: Camera3D
var interior_view := false
var interior_look_yaw := 0.0
var interior_look_pitch := -0.035
var player_skin_index := 2
var traffic_vehicles: Array[Node3D] = []
var pedestrians: Array[Node3D] = []
var screen_layer: CanvasLayer
var game_started := false
var current_mode := "DERBY"
var race_points: Array[Vector3] = []
var race_checkpoint := 0
var race_lap := 1
var race_total_laps := 3
var race_finished := false
var race_ai_checkpoint: Dictionary = {}
var race_ai_finished := false
var selected_car_index := 0
var preview_car: RigidBody3D
var game_result_shown := false
var game_ui_layer: CanvasLayer
var wallet := 0
var owned_cars: Array = [0]
var car_upgrades: Dictionary = {}
var car_paints: Dictionary = {}
var car_rims: Dictionary = {}
var car_kits: Dictionary = {}
var car_accessories: Dictionary = {}
var garage_car_index := 0
var opponent_corner_label: Label
var derby_total_opponents := 0
var reward_paid_this_event := false
var _dynamic_lights: Array[OmniLight3D] = []
var _mobile_light_update_timer := 0.0

# Android-only watchdog. The worker thread checks whether the main game loop
# has produced a heartbeat within the last 10 seconds.
var _watchdog_mutex := Mutex.new()
var _watchdog_thread: Thread
var _watchdog_last_heartbeat_usec := 0
var _watchdog_running := false

const DIAGNOSTIC_LOG_PATH := "user://drivemaster.log"
const DIAGNOSTIC_LOG_MAX_BYTES := 1048576

func _log_diagnostic(message: String) -> void:
	var file_mode := FileAccess.READ_WRITE if FileAccess.file_exists(DIAGNOSTIC_LOG_PATH) else FileAccess.WRITE
	if file_mode == FileAccess.READ_WRITE:
		var existing := FileAccess.open(DIAGNOSTIC_LOG_PATH, FileAccess.READ)
		if existing != null:
			var current_size := existing.get_length()
			existing.close()
			if current_size > DIAGNOSTIC_LOG_MAX_BYTES:
				file_mode = FileAccess.WRITE
	var log_file := FileAccess.open(DIAGNOSTIC_LOG_PATH, file_mode)
	if log_file == null:
		push_warning("DriveMaster could not open diagnostic log: %s" % error_string(FileAccess.get_open_error()))
		return
	log_file.seek_end()
	var stamp := Time.get_datetime_string_from_system(true, true)
	log_file.store_line("[%s] %s" % [stamp, message])
	log_file.flush()
	log_file.close()

func _log_runtime_snapshot() -> void:
	_log_diagnostic("Runtime | OS=%s | features=%s | renderer=%s | FPS=%d | mode=%s" % [
		OS.get_name(),
		", ".join(OS.get_cmdline_user_args()) if not OS.get_cmdline_user_args().is_empty() else "no-user-args",
		str(ProjectSettings.get_setting("rendering/renderer/rendering_method", "unknown")),
		Engine.get_frames_per_second(),
		current_mode
	])


func _start_android_watchdog() -> void:
	_watchdog_mutex.lock()
	_watchdog_last_heartbeat_usec = Time.get_ticks_usec()
	_watchdog_running = true
	_watchdog_mutex.unlock()
	_watchdog_thread = Thread.new()
	var start_error := _watchdog_thread.start(_android_watchdog_worker)
	if start_error != OK:
		_watchdog_mutex.lock()
		_watchdog_running = false
		_watchdog_mutex.unlock()
		push_warning("DriveMaster watchdog could not start: %s" % error_string(start_error))

func _android_watchdog_worker() -> void:
	while true:
		_watchdog_mutex.lock()
		var keep_running := _watchdog_running
		var last_heartbeat := _watchdog_last_heartbeat_usec
		_watchdog_mutex.unlock()
		if not keep_running:
			return
		if Time.get_ticks_usec() - last_heartbeat > 10_000_000:
			# Terminate only this Android app process; do not reboot the device.
			OS.kill(OS.get_process_id())
			return
		OS.delay_msec(250)

func _exit_tree() -> void:
	_log_diagnostic("Lifecycle: main scene exiting")
	if _watchdog_thread != null and _watchdog_thread.is_started():
		_watchdog_mutex.lock()
		_watchdog_running = false
		_watchdog_mutex.unlock()
		_watchdog_thread.wait_to_finish()

const PAINT_NAMES := ["ARCTIC", "RACING RED", "ELECTRIC BLUE", "LIME", "SUNSET ORANGE", "VIOLET", "GRAPHITE", "GOLD", "PEARL"]
const PAINT_COLORS := [Color(0.88,0.91,0.94), Color(0.78,0.055,0.035), Color(0.035,0.27,0.88), Color(0.22,0.78,0.16), Color(0.96,0.27,0.035), Color(0.40,0.12,0.72), Color(0.10,0.12,0.15), Color(0.82,0.60,0.08), Color(0.60,0.74,0.76)]
const RIM_NAMES := ["SILVER", "BLACK", "GOLD", "BRONZE", "WHITE", "GUNMETAL"]
const RIM_COLORS := [Color(0.72,0.77,0.82), Color(0.035,0.04,0.05), Color(0.82,0.58,0.12), Color(0.42,0.22,0.11), Color(0.92,0.93,0.94), Color(0.22,0.27,0.32)]
const BODY_KIT_NAMES := ["STOCK", "TRACK", "ARMORED"]
const ACCESSORY_NAMES := ["STOCK", "ROOF RACK", "REAR WING", "BULL BAR", "HOOD SCOOP", "SIDE STEPS"]
const SKIN_NAMES := ["LIGHT", "FAIR", "MEDIUM", "TAN", "BROWN", "DARK", "OLIVE", "CUSTOM AMBER"]
const SKIN_COLORS := [Color(0.94,0.76,0.63), Color(0.82,0.61,0.47), Color(0.70,0.48,0.34), Color(0.58,0.36,0.24), Color(0.43,0.26,0.18), Color(0.27,0.16,0.12), Color(0.60,0.48,0.32), Color(0.76,0.48,0.29)]

func _ready() -> void:
	_log_diagnostic("========== DriveMaster session started ==========")
	_log_runtime_snapshot()
	# Start monitoring before scene setup so a startup hang is covered too.
	if OS.has_feature("android"):
		_log_diagnostic("Android watchdog starting; timeout=10 seconds")
		_start_android_watchdog()
	# Keep the renderer responsive on entry-level Android hardware without
	# reducing scene detail, texture quality, lighting effects, or physics rate.
	if OS.has_feature("mobile"):
		# Keep every scene asset and visual effect, but align the simulation rate
		# with the mobile frame cap and reduce only the internal 3D render size.
		# The 2D interface remains full resolution.
		Engine.max_fps = 30
		Engine.physics_ticks_per_second = 30
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		get_viewport().scaling_3d_scale = 0.65
	_log_diagnostic("Startup: loading saved progress")
	_load_progress()
	_log_diagnostic("Startup: building intro screen")
	_build_intro()
	_log_diagnostic("Startup: intro screen ready")

func _process(delta: float) -> void:
	if OS.has_feature("android"):
		_watchdog_mutex.lock()
		_watchdog_last_heartbeat_usec = Time.get_ticks_usec()
		_watchdog_mutex.unlock()
	if not game_started and is_instance_valid(preview_car):
		preview_car.rotation.y += delta * 0.32
	_update_city_traffic(delta)
	_update_pedestrians(delta)
	if OS.has_feature("mobile") and game_started and is_instance_valid(player):
		_mobile_light_update_timer -= delta
		if _mobile_light_update_timer <= 0.0:
			_mobile_light_update_timer = 0.35
			_update_nearby_lights()

func _update_nearby_lights() -> void:
	if not is_instance_valid(player):
		return
	# Keep every street/arena lamp in the world, but only submit nearby point
	# lights to the mobile renderer. The lamp poles and all other scenery stay.
	if OS.has_feature("mobile"):
		# Keep every lamp in the scene, but illuminate with only the two nearest
		# fixtures at once to limit clustered-light work on mobile GLES drivers.
		var nearby: Array[OmniLight3D] = []
		for lamp in _dynamic_lights:
			if is_instance_valid(lamp):
				lamp.visible = false
				if lamp.global_position.distance_squared_to(player.global_position) <= 72.0 * 72.0:
					nearby.append(lamp)
		nearby.sort_custom(func(a: OmniLight3D, b: OmniLight3D) -> bool:
			return a.global_position.distance_squared_to(player.global_position) < b.global_position.distance_squared_to(player.global_position)
		)
		for i in range(mini(2, nearby.size())):
			nearby[i].visible = true
	else:
		for lamp in _dynamic_lights:
			if is_instance_valid(lamp):
				lamp.visible = true

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			touch_points[event.index] = event.position
		else:
			touch_points.erase(event.index)
		_update_touch_controls()
	elif event is InputEventScreenDrag:
		touch_points[event.index] = event.position
		if interior_view and event.position.y < get_viewport().get_visible_rect().size.y * 0.62:
			interior_look_yaw = clampf(interior_look_yaw - event.relative.x * 0.0045, -1.15, 1.15)
			interior_look_pitch = clampf(interior_look_pitch - event.relative.y * 0.0035, -0.48, 0.34)
		_update_touch_controls()

func _update_touch_controls() -> void:
	var size := get_viewport().get_visible_rect().size
	if walking_mode:
		var walk_x := 0.0
		var walk_y := 0.0
		for point in touch_points.values():
			var p: Vector2 = point
			if p.y >= size.y * 0.62:
				if p.x < size.x * 0.25: walk_x -= 1.0
				elif p.x < size.x * 0.50: walk_x += 1.0
				elif p.x >= size.x * 0.78: walk_y -= 1.0
				elif p.x >= size.x * 0.55: walk_y += 1.0
		walk_axis = Vector2(walk_x, walk_y).limit_length(1.0)
		return
	var left_pressed := false
	var right_pressed := false
	touch_accel = false
	touch_reverse = false
	for point in touch_points.values():
		var p: Vector2 = point
		if p.y >= size.y * 0.62:
			var x_ratio := p.x / maxf(size.x, 1.0)
			# These ranges line up with the visible left/right pads and pedals.
			if x_ratio < 0.125:
				left_pressed = true
			elif x_ratio < 0.24:
				right_pressed = true
			elif x_ratio >= 0.82:
				touch_accel = true
			elif x_ratio >= 0.68:
				touch_reverse = true
	steer_axis = float(right_pressed) - float(left_pressed)

func _build_intro() -> void:
	screen_layer = CanvasLayer.new()
	screen_layer.layer = 10
	add_child(screen_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("h_separation", 0)
	screen_layer.add_child(root)

	var background := ColorRect.new()
	background.color = Color.BLACK
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(background)

	var center := VBoxContainer.new()
	center.set_anchors_preset(Control.PRESET_CENTER)
	center.position = Vector2(-500, -255)
	center.size = Vector2(1000, 510)
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 26)
	root.add_child(center)

	var logo := Label.new()
	logo.text = "DEMOLITION DERBY"
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.add_theme_font_size_override("font_size", 42)
	logo.add_theme_color_override("font_color", Color(0.94, 0.94, 0.94))
	center.add_child(logo)

	var intro := Label.new()
	intro.text = "A super-realistic derby game. Beautiful scenery, lots of cars, races and derbies. A free-drive mode where you can explore beautiful cities and landscapes while still being able to collide. Satisfying vehicle damage and soft-body-inspired physics.\n\nCars must be unlocked with event winnings. Win races and derbies to earn money, then spend it upgrading your cars.\n\nDrive against intelligent AI when you want company, or race and play with friends in online multiplayer. Chat with other players in-game and play together across Windows, Android and Linux. Multiplayer requires an internet connection. macOS is not supported."
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.add_theme_font_size_override("font_size", 21)
	intro.add_theme_color_override("font_color", Color(0.82, 0.84, 0.86))
	center.add_child(intro)

	var ok := Button.new()
	ok.text = "OK"
	ok.custom_minimum_size = Vector2(180, 58)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.add_theme_font_size_override("font_size", 23)
	ok.pressed.connect(_show_main_menu)
	center.add_child(ok)

func _show_main_menu() -> void:
	_log_diagnostic("UI: transitioning from intro to main menu")
	var fade := ColorRect.new()
	fade.color = Color.BLACK
	fade.modulate.a = 0.0
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen_layer.add_child(fade)
	var tween := create_tween()
	tween.tween_property(fade, "modulate:a", 1.0, 0.45)
	tween.tween_callback(func():
		for child in screen_layer.get_children():
			child.queue_free()
		_build_main_menu()
		fade.queue_free()
	)

func _build_main_menu() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen_layer.add_child(root)
	_build_menu_panorama(root)
	var background := ColorRect.new()
	background.color = Color(0.008, 0.012, 0.020, 0.42)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(background)

	var title := Label.new()
	title.text = "DEMOLITION DERBY"
	title.position = Vector2(70, 55)
	title.add_theme_font_size_override("font_size", 44)
	title.add_theme_color_override("font_color", Color(0.95, 0.95, 0.95))
	root.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "DRIVE. CRASH. REBUILD. REPEAT."
	subtitle.position = Vector2(74, 112)
	subtitle.add_theme_font_size_override("font_size", 17)
	subtitle.add_theme_color_override("font_color", Color(0.55, 0.58, 0.62))
	root.add_child(subtitle)

	var menu := VBoxContainer.new()
	menu.position = Vector2(75, 205)
	menu.size = Vector2(390, 390)
	menu.add_theme_constant_override("separation", 16)
	root.add_child(menu)
	_add_menu_button(menu, "DEMOLITION DERBY", func(): _start_game("DERBY"))
	_add_menu_button(menu, "FREE DRIVE", func(): _start_game("FREE DRIVE"))
	_add_menu_button(menu, "RACE  ·  3 LAPS", func(): _start_game("RACE"))
	_add_menu_button(menu, "MULTIPLAYER  ·  COMING SOON", func(): _show_notice("Online multiplayer and cross-platform play are planned for a future update."))
	_add_menu_button(menu, "GARAGE  ·  %d CARS" % CAR_CATALOG.size(), _build_garage)
	var cash_label := Label.new()
	cash_label.text = "CASH   $%s" % _format_cash(wallet)
	cash_label.position = Vector2(970, 58)
	cash_label.size = Vector2(250, 48)
	cash_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cash_label.add_theme_font_size_override("font_size", 25)
	cash_label.add_theme_color_override("font_color", Color(0.70, 0.88, 0.58))
	root.add_child(cash_label)
	var footer := Label.new()
	footer.text = "ANDROID BUILD  •  EARLY PROTOTYPE"
	footer.position = Vector2(75, 650)
	footer.add_theme_font_size_override("font_size", 14)
	footer.add_theme_color_override("font_color", Color(0.42, 0.45, 0.49))
	root.add_child(footer)


func _build_menu_panorama(root: Control) -> void:
	# A lightweight 3D city panorama behind the menu UI. It is generated from
	# original geometry, so it needs no external/copyrighted game assets.
	var panorama := SubViewportContainer.new()
	panorama.name = "MainMenuPanorama"
	panorama.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panorama.stretch = true
	panorama.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(panorama)
	root.move_child(panorama, 0)

	var viewport := SubViewport.new()
	viewport.name = "PanoramaViewport"
	viewport.size = Vector2i(1280, 720)
	viewport.own_world_3d = true
	viewport.transparent_bg = false
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	panorama.add_child(viewport)

	var world := Node3D.new()
	world.name = "PanoramaWorld"
	viewport.add_child(world)
	var environment_node := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.035, 0.085, 0.16)
	sky_material.sky_horizon_color = Color(0.95, 0.40, 0.19)
	sky_material.ground_bottom_color = Color(0.025, 0.032, 0.045)
	sky_material.ground_horizon_color = Color(0.18, 0.12, 0.12)
	sky_material.sun_angle_max = 18.0
	sky_material.sun_curve = 0.12
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.43, 0.48, 0.58)
	environment.ambient_light_energy = 0.65
	environment_node.environment = environment
	world.add_child(environment_node)

	var camera := Camera3D.new()
	camera.position = Vector3(0, 8.5, 28)
	camera.fov = 62.0
	camera.current = true
	world.add_child(camera)
	camera.look_at(Vector3(0, 5.2, -18), Vector3.UP)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-28, -24, 0)
	sun.light_color = Color(1.0, 0.72, 0.53)
	sun.light_energy = 1.15
	world.add_child(sun)

	var ground := MeshInstance3D.new()
	var ground_mesh := PlaneMesh.new()
	ground_mesh.size = Vector2(220, 150)
	ground.mesh = ground_mesh
	ground.position = Vector3(0, -0.15, -28)
	var ground_mat := StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.075, 0.085, 0.095)
	ground_mat.roughness = 0.96
	ground.material_override = ground_mat
	world.add_child(ground)

	# Layered skyline: varied heights, silhouettes, rooftop details and warm
	# windows create a wide city view without expensive real-time effects.
	var rng := RandomNumberGenerator.new()
	rng.seed = 62828
	for i in range(46):
		var depth := rng.randf_range(-48.0, -8.0)
		var x := -62.0 + float(i) * 2.75 + rng.randf_range(-1.0, 1.0)
		var width := rng.randf_range(1.8, 4.8)
		var height := rng.randf_range(5.0, 24.0)
		var building := MeshInstance3D.new()
		var block := BoxMesh.new()
		block.size = Vector3(width, height, rng.randf_range(3.0, 7.0))
		building.mesh = block
		building.position = Vector3(x, height * 0.5 - 0.1, depth)
		var material := StandardMaterial3D.new()
		var tone := rng.randf_range(0.055, 0.19)
		material.albedo_color = Color(tone * 0.78, tone * 0.88, tone * 1.08)
		material.roughness = 0.88
		building.material_override = material
		world.add_child(building)
		if i % 2 == 0:
			var crown := MeshInstance3D.new()
			var crown_mesh := BoxMesh.new()
			crown_mesh.size = Vector3(width * 0.42, rng.randf_range(1.0, 3.2), 0.8)
			crown.mesh = crown_mesh
			crown.position = building.position + Vector3(0, height * 0.5 + 0.8, 0)
			crown.material_override = material
			world.add_child(crown)
		# Sparse lit window strips add scale while keeping draw calls bounded.
		if i % 3 == 0:
			var windows := MeshInstance3D.new()
			var window_mesh := BoxMesh.new()
			window_mesh.size = Vector3(width * 0.58, maxf(1.0, height * 0.62), 0.035)
			windows.mesh = window_mesh
			windows.position = building.position + Vector3(0, 0, block.size.z * 0.5 + 0.025)
			var window_mat := StandardMaterial3D.new()
			window_mat.albedo_color = Color(0.75, 0.48, 0.23, 0.72)
			window_mat.emission_enabled = true
			window_mat.emission = Color(0.42, 0.19, 0.055)
			window_mat.emission_energy_multiplier = 0.65
			windows.material_override = window_mat
			world.add_child(windows)

	# Low dark hills and a few distant towers break up the flat horizon.
	for i in range(7):
		var hill := MeshInstance3D.new()
		var hill_mesh := SphereMesh.new()
		hill_mesh.radius = rng.randf_range(9.0, 17.0)
		hill_mesh.height = rng.randf_range(5.0, 9.0)
		hill.mesh = hill_mesh
		hill.position = Vector3(-58.0 + i * 19.0, -1.5, -56.0)
		var hill_mat := StandardMaterial3D.new()
		hill_mat.albedo_color = Color(0.055, 0.085, 0.095)
		hill_mat.roughness = 1.0
		hill.material_override = hill_mat
		world.add_child(hill)


func _add_menu_button(parent: VBoxContainer, caption: String, action: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(390, 58)
	button.add_theme_font_size_override("font_size", 19)
	button.pressed.connect(action)
	parent.add_child(button)

func _build_garage() -> void:
	preview_car = null
	garage_car_index = clampi(garage_car_index, 0, CAR_CATALOG.size() - 1)
	for child in screen_layer.get_children():
		child.queue_free()
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen_layer.add_child(root)
	var bg := ColorRect.new()
	bg.color = Color(0.012, 0.016, 0.021)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var title := Label.new()
	title.text = "GARAGE / VEHICLE COLLECTION"
	title.position = Vector2(38, 22)
	title.add_theme_font_size_override("font_size", 32)
	root.add_child(title)
	var cash := Label.new()
	cash.text = "CASH  $%s" % _format_cash(wallet)
	cash.position = Vector2(850, 25)
	cash.size = Vector2(270, 42)
	cash.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cash.add_theme_font_size_override("font_size", 26)
	cash.add_theme_color_override("font_color", Color(0.70, 0.88, 0.58))
	root.add_child(cash)
	var back := Button.new()
	back.text = "BACK"
	back.position = Vector2(1140, 22)
	back.size = Vector2(100, 44)
	back.pressed.connect(_return_to_main_menu)
	root.add_child(back)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(38, 88)
	scroll.size = Vector2(385, 575)
	root.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 7)
	scroll.add_child(list)
	for i in range(CAR_CATALOG.size()):
		var profile: Dictionary = CAR_CATALOG[i]
		var option := Button.new()
		option.custom_minimum_size = Vector2(360, 56)
		var status := "OWNED" if _is_car_owned(i) else "$%s" % _format_cash(int(profile["price"]))
		option.text = "%02d   %s\n       %s" % [i + 1, profile["name"], status]
		option.alignment = HORIZONTAL_ALIGNMENT_LEFT
		option.add_theme_font_size_override("font_size", 15)
		option.pressed.connect(_select_garage_car.bind(i))
		list.add_child(option)
	var panel := Panel.new()
	panel.position = Vector2(442, 88)
	panel.size = Vector2(798, 575)
	root.add_child(panel)
	var chosen: Dictionary = CAR_CATALOG[garage_car_index]
	var is_owned := _is_car_owned(garage_car_index)
	var levels := _get_upgrade_levels(garage_car_index)
	var name_label := Label.new()
	name_label.text = "%s   /   %s" % [chosen["name"], chosen["tier"]]
	name_label.position = Vector2(18, 10)
	name_label.add_theme_font_size_override("font_size", 25)
	panel.add_child(name_label)
	var viewport_container := SubViewportContainer.new()
	viewport_container.position = Vector2(12, 48)
	viewport_container.size = Vector2(774, 292)
	viewport_container.stretch = true
	panel.add_child(viewport_container)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1000, 430)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport_container.add_child(viewport)
	var preview_world := Node3D.new()
	viewport.add_child(preview_world)
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.025, 0.038, 0.052)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.65, 0.72, 0.82)
	env.ambient_light_energy = 0.95
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = not OS.has_feature("mobile")
	env.glow_intensity = 0.2
	world_env.environment = env
	preview_world.add_child(world_env)
	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-36, -32, 0)
	key_light.light_energy = 2.0
	key_light.shadow_enabled = true
	preview_world.add_child(key_light)
	var fill_light := DirectionalLight3D.new()
	fill_light.rotation_degrees = Vector3(-18, 145, 0)
	fill_light.light_color = Color(0.45, 0.62, 1.0)
	fill_light.light_energy = 0.65
	preview_world.add_child(fill_light)
	var camera := Camera3D.new()
	camera.position = Vector3(5.7, 3.0, 8.4)
	camera.fov = 32
	preview_world.add_child(camera)
	camera.look_at(Vector3(0, 0.88, 0), Vector3.UP)
	var floor := MeshInstance3D.new()
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(40, 40)
	floor.mesh = floor_mesh
	floor.position.y = -0.04
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.065, 0.078, 0.09)
	floor_mat.metallic = 0.18
	floor_mat.roughness = 0.62
	floor.material_override = floor_mat
	preview_world.add_child(floor)
	preview_car = _make_car("GaragePreview", _get_car_paint(garage_car_index), Vector3(0, -0.05, 0), false, garage_car_index, preview_world)
	preview_car.freeze = true
	preview_car.collision_layer = 0
	preview_car.collision_mask = 0
	preview_car.rotation.y = -0.48
	var stats := Label.new()
	stats.text = "%s  |  %d km/h  |  HANDLING %.1f  |  ARMOR %d" % [
		chosen["class"],
		int((float(chosen["max_speed"]) + int(levels["engine"]) * 1.5) * 3.6),
		float(chosen["handling"]) + int(levels["handling"]) * 0.20,
		int(float(chosen["durability"]) * (1.0 + int(levels["armor"]) * 0.14))
	]
	stats.position = Vector2(18, 344)
	stats.size = Vector2(760, 28)
	stats.add_theme_font_size_override("font_size", 16)
	panel.add_child(stats)
	var skin_label := Label.new()
	skin_label.text = "DRIVER SKIN  ·  %s" % SKIN_NAMES[player_skin_index]
	skin_label.position = Vector2(18, 445)
	skin_label.size = Vector2(300, 30)
	skin_label.add_theme_font_size_override("font_size", 15)
	panel.add_child(skin_label)
	var skin_prev := Button.new()
	skin_prev.text = "◀"
	skin_prev.position = Vector2(320, 443)
	skin_prev.size = Vector2(48, 32)
	skin_prev.pressed.connect(_cycle_player_skin.bind(-1))
	panel.add_child(skin_prev)
	var skin_next := Button.new()
	skin_next.text = "▶"
	skin_next.position = Vector2(372, 443)
	skin_next.size = Vector2(48, 32)
	skin_next.pressed.connect(_cycle_player_skin.bind(1))
	panel.add_child(skin_next)
	var status_label := Label.new()
	if is_owned:
		status_label.text = "OWNED  ·  %s  ·  PAINT: %s  ·  RIMS: %s  ·  KIT: %s" % [
			"ACTIVE CAR" if selected_car_index == garage_car_index else "IN COLLECTION",
			_get_paint_name(garage_car_index),
			RIM_NAMES[_get_rim_index(garage_car_index)],
			BODY_KIT_NAMES[_get_kit_index(garage_car_index)]
		]
	else:
		status_label.text = "LOCKED  ·  PURCHASE PRICE  $%s" % _format_cash(int(chosen["price"]))
	status_label.position = Vector2(18, 373)
	status_label.size = Vector2(760, 25)
	status_label.add_theme_font_size_override("font_size", 15)
	status_label.add_theme_color_override("font_color", Color(0.72, 0.80, 0.88))
	panel.add_child(status_label)
	var paint_prev := Button.new()
	paint_prev.text = "◀ PAINT"
	paint_prev.position = Vector2(18, 407)
	paint_prev.size = Vector2(135, 38)
	paint_prev.disabled = not is_owned
	paint_prev.pressed.connect(_cycle_garage_custom.bind("paint", -1))
	panel.add_child(paint_prev)
	var paint_next := Button.new()
	paint_next.text = "PAINT ▶"
	paint_next.position = Vector2(160, 407)
	paint_next.size = Vector2(135, 38)
	paint_next.disabled = not is_owned
	paint_next.pressed.connect(_cycle_garage_custom.bind("paint", 1))
	panel.add_child(paint_next)
	var rim_prev := Button.new()
	rim_prev.text = "◀ RIMS"
	rim_prev.position = Vector2(315, 407)
	rim_prev.size = Vector2(125, 38)
	rim_prev.disabled = not is_owned
	rim_prev.pressed.connect(_cycle_garage_custom.bind("rim", -1))
	panel.add_child(rim_prev)
	var rim_next := Button.new()
	rim_next.text = "RIMS ▶"
	rim_next.position = Vector2(447, 407)
	rim_next.size = Vector2(125, 38)
	rim_next.disabled = not is_owned
	rim_next.pressed.connect(_cycle_garage_custom.bind("rim", 1))
	panel.add_child(rim_next)
	var kit_button := Button.new()
	kit_button.text = "BODY KIT  ·  %s" % BODY_KIT_NAMES[_get_kit_index(garage_car_index)]
	kit_button.position = Vector2(580, 407)
	kit_button.size = Vector2(195, 38)
	kit_button.disabled = not is_owned
	kit_button.pressed.connect(_cycle_garage_custom.bind("kit", 1))
	panel.add_child(kit_button)
	var accessory_button := Button.new()
	accessory_button.text = "ACCESSORY  ·  %s  (TAP TO CYCLE)" % ACCESSORY_NAMES[_get_accessory_index(garage_car_index)]
	accessory_button.position = Vector2(18, 480)
	accessory_button.size = Vector2(757, 30)
	accessory_button.disabled = not is_owned
	accessory_button.pressed.connect(_cycle_garage_custom.bind("accessory", 1))
	panel.add_child(accessory_button)
	var upgrade_names := ["ENGINE", "HANDLING", "ARMOR"]
	var upgrade_kinds := ["engine", "handling", "armor"]
	var upgrade_x := [18.0, 278.0, 538.0]
	for i in range(upgrade_kinds.size()):
		var kind: String = upgrade_kinds[i]
		var level := int(levels[kind])
		var cost := _upgrade_cost(kind, level)
		var upgrade := Button.new()
		upgrade.text = "%s  %d/5\nUPGRADE  $%s" % [upgrade_names[i], level, _format_cash(cost)]
		upgrade.position = Vector2(upgrade_x[i], 516)
		upgrade.size = Vector2(242, 40)
		upgrade.disabled = not is_owned or level >= 5
		upgrade.pressed.connect(_buy_upgrade.bind(kind))
		panel.add_child(upgrade)
	var action := Button.new()
	if is_owned:
		action.text = "USE THIS CAR" if selected_car_index != garage_car_index else "ACTIVE CAR  ·  SELECTED"
		action.disabled = selected_car_index == garage_car_index
		action.pressed.connect(_activate_garage_car)
	else:
		action.text = "BUY CAR  ·  $%s" % _format_cash(int(chosen["price"]))
		action.disabled = wallet < int(chosen["price"])
		action.pressed.connect(_purchase_garage_car)
	action.position = Vector2(18, 548)
	action.size = Vector2(757, 25)
	action.add_theme_font_size_override("font_size", 19)
	panel.add_child(action)

func _select_garage_car(index: int) -> void:
	garage_car_index = clampi(index, 0, CAR_CATALOG.size() - 1)
	_build_garage()

func _is_car_owned(index: int) -> bool:
	return owned_cars.has(index)

func _load_progress() -> void:
	var save := ConfigFile.new()
	var error := save.load("user://drivemaster_progress.cfg")
	if error != OK:
		return
	wallet = maxi(0, int(save.get_value("career", "cash", 0)))
	owned_cars.clear()
	var loaded_owned: Variant = save.get_value("garage", "owned", [0])
	if loaded_owned is Array:
		for value in loaded_owned:
			var index := int(value)
			if index >= 0 and index < CAR_CATALOG.size() and not owned_cars.has(index):
				owned_cars.append(index)
	if not owned_cars.has(0):
		owned_cars.append(0)
	var loaded_selected := int(save.get_value("garage", "selected", 0))
	selected_car_index = loaded_selected if _is_car_owned(loaded_selected) else 0
	var loaded_upgrades: Variant = save.get_value("garage", "upgrades", {})
	var loaded_paints: Variant = save.get_value("garage", "paints", {})
	var loaded_rims: Variant = save.get_value("garage", "rims", {})
	var loaded_kits: Variant = save.get_value("garage", "kits", {})
	var loaded_accessories: Variant = save.get_value("garage", "accessories", {})
	player_skin_index = clampi(int(save.get_value("player", "skin", 2)), 0, SKIN_COLORS.size() - 1)
	if loaded_upgrades is Dictionary:
		car_upgrades = loaded_upgrades
	if loaded_paints is Dictionary:
		car_paints = loaded_paints
	if loaded_rims is Dictionary:
		car_rims = loaded_rims
	if loaded_kits is Dictionary:
		car_kits = loaded_kits
	if loaded_accessories is Dictionary:
		car_accessories = loaded_accessories

func _save_progress() -> void:
	var save := ConfigFile.new()
	save.set_value("career", "cash", wallet)
	save.set_value("garage", "owned", owned_cars)
	save.set_value("garage", "selected", selected_car_index)
	save.set_value("garage", "upgrades", car_upgrades)
	save.set_value("garage", "paints", car_paints)
	save.set_value("garage", "rims", car_rims)
	save.set_value("garage", "kits", car_kits)
	save.set_value("garage", "accessories", car_accessories)
	save.set_value("player", "skin", player_skin_index)
	var error := save.save("user://drivemaster_progress.cfg")
	if error != OK:
		push_warning("DriveMaster progress could not be saved: %s" % error_string(error))

func _format_cash(amount: int) -> String:
	var raw := str(maxi(0, amount))
	var formatted := ""
	for i in range(raw.length()):
		if i > 0 and (raw.length() - i) % 3 == 0:
			formatted += ","
		formatted += raw.substr(i, 1)
	return formatted

func _get_upgrade_levels(index: int) -> Dictionary:
	var defaults := {"engine": 0, "handling": 0, "armor": 0}
	var raw: Variant = car_upgrades.get(str(index), {})
	if raw is Dictionary:
		for kind in defaults.keys():
			defaults[kind] = clampi(int(raw.get(kind, 0)), 0, 5)
	return defaults

func _upgrade_cost(kind: String, level: int) -> int:
	var base := 3500
	if kind == "handling":
		base = 3000
	elif kind == "armor":
		base = 4000
	return base * (level + 1)

func _get_paint_index(index: int) -> int:
	return int(car_paints.get(str(index), -1))

func _get_car_paint(index: int) -> Color:
	var paint_index := _get_paint_index(index)
	if paint_index < 0:
		var factory_paint: Color = CAR_CATALOG[index]["paint"]
		return factory_paint
	return PAINT_COLORS[clampi(paint_index, 0, PAINT_COLORS.size() - 1)]

func _get_paint_name(index: int) -> String:
	var paint_index := _get_paint_index(index)
	return "FACTORY" if paint_index < 0 else PAINT_NAMES[clampi(paint_index, 0, PAINT_NAMES.size() - 1)]

func _get_rim_index(index: int) -> int:
	return clampi(int(car_rims.get(str(index), 0)), 0, RIM_COLORS.size() - 1)

func _get_rim_color(index: int) -> Color:
	return RIM_COLORS[_get_rim_index(index)]

func _get_kit_index(index: int) -> int:
	return clampi(int(car_kits.get(str(index), 0)), 0, BODY_KIT_NAMES.size() - 1)


func _get_player_skin_color() -> Color:
	return SKIN_COLORS[clampi(player_skin_index, 0, SKIN_COLORS.size() - 1)]

func _cycle_player_skin(step: int) -> void:
	player_skin_index = posmod(player_skin_index + step, SKIN_COLORS.size())
	_save_progress()
	_build_garage()

func _get_accessory_index(index: int) -> int:
	return clampi(int(car_accessories.get(str(index), 0)), 0, ACCESSORY_NAMES.size() - 1)

func _cycle_garage_custom(kind: String, step: int) -> void:
	if not _is_car_owned(garage_car_index):
		return
	var key := str(garage_car_index)
	if kind == "paint":
		var current := _get_paint_index(garage_car_index)
		if current < 0:
			current = 0 if step > 0 else PAINT_COLORS.size() - 1
		else:
			current = posmod(current + step, PAINT_COLORS.size())
		car_paints[key] = current
	elif kind == "rim":
		car_rims[key] = posmod(_get_rim_index(garage_car_index) + step, RIM_COLORS.size())
	elif kind == "kit":
		car_kits[key] = posmod(_get_kit_index(garage_car_index) + step, BODY_KIT_NAMES.size())
	elif kind == "accessory":
		car_accessories[key] = posmod(_get_accessory_index(garage_car_index) + step, ACCESSORY_NAMES.size())
	_save_progress()
	_build_garage()

func _purchase_garage_car() -> void:
	if _is_car_owned(garage_car_index):
		return
	var price := int(CAR_CATALOG[garage_car_index]["price"])
	if wallet < price:
		_show_notice("You need $%s more to buy this car." % _format_cash(price - wallet))
		return
	wallet -= price
	owned_cars.append(garage_car_index)
	selected_car_index = garage_car_index
	_save_progress()
	_build_garage()

func _activate_garage_car() -> void:
	if not _is_car_owned(garage_car_index):
		return
	selected_car_index = garage_car_index
	_save_progress()
	_return_to_main_menu()

func _buy_upgrade(kind: String) -> void:
	if not _is_car_owned(garage_car_index):
		return
	var levels := _get_upgrade_levels(garage_car_index)
	var level := int(levels[kind])
	if level >= 5:
		return
	var cost := _upgrade_cost(kind, level)
	if wallet < cost:
		_show_notice("You need $%s more for this upgrade." % _format_cash(cost - wallet))
		return
	wallet -= cost
	levels[kind] = level + 1
	car_upgrades[str(garage_car_index)] = levels
	_save_progress()
	_build_garage()

func _return_to_main_menu() -> void:
	_log_diagnostic("Game: returning to main menu from mode=%s elapsed=%.2f" % [current_mode, elapsed])
	game_started = false
	game_result_shown = false
	for child in get_children():
		if child != screen_layer:
			child.queue_free()
	for child in screen_layer.get_children():
		child.queue_free()
	player = null
	if is_instance_valid(walker): walker.queue_free()
	walker = null
	walking_mode = false
	opponents.clear()
	camera_rig = null
	chase_camera = null
	game_ui_layer = null
	_build_main_menu()

func _show_notice(message: String) -> void:
	var dialog := AcceptDialog.new()
	dialog.dialog_text = message
	dialog.title = "COMING SOON"
	add_child(dialog)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered()

func _set_loading_status(message: String) -> void:
	var label := screen_layer.get_node_or_null("LoadingScreen/Status") as Label
	if is_instance_valid(label):
		label.text = message

func _start_game(mode: String) -> void:
	_log_diagnostic("Game: requested mode=%s" % mode)
	for child in get_children():
		if child != screen_layer:
			child.queue_free()
	for child in screen_layer.get_children():
		child.queue_free()
	_dynamic_lights.clear()
	traffic_vehicles.clear()
	pedestrians.clear()
	interior_view = false
	walking_mode = false
	walk_axis = Vector2.ZERO
	if is_instance_valid(walker):
		walker.queue_free()
	walker = null
	touch_points.clear()
	touch_accel = false
	touch_reverse = false
	steer_axis = 0.0
	current_mode = mode
	game_started = true
	game_result_shown = false
	reward_paid_this_event = false
	opponent_corner_label = null
	derby_total_opponents = 0
	_build_loading_screen()
	_log_diagnostic("Game: loading screen ready; beginning world build for mode=%s" % current_mode)
	await get_tree().process_frame
	_set_loading_status("BUILDING WORLD  ·  PLEASE WAIT")
	_log_diagnostic("Game: building world")
	race_finished = false
	race_ai_finished = false
	elapsed = 0.0
	opponents.clear()
	await _build_world()
	_log_diagnostic("Game: world build completed for mode=%s" % current_mode)
	if not game_started:
		_log_diagnostic("Game: world build aborted because game_started became false")
		return
	if current_mode == "RACE":
		_set_loading_status("PREPARING RACE ROUTE")
		_build_race_route()
		_log_diagnostic("Game: race route built")
	_set_loading_status("BUILDING PLAYER CAR")
	_build_player()
	_log_diagnostic("Game: player car built")
	await get_tree().process_frame
	if current_mode == "DERBY" or current_mode == "RACE":
		_set_loading_status("BUILDING OPPONENT CARS")
		await _build_opponents()
		_log_diagnostic("Game: opponents built; count=%d" % opponents.size())
	_set_loading_status("STARTING CAMERA AND CONTROLS")
	_build_camera()
	_build_ui()
	_log_diagnostic("Game: camera and UI built")
	await get_tree().process_frame
	var loading_screen := screen_layer.get_node_or_null("LoadingScreen")
	if is_instance_valid(loading_screen):
		loading_screen.queue_free()

func _physics_process(delta: float) -> void:
	if not game_started or not is_instance_valid(player):
		return
	elapsed += delta
	if walking_mode and is_instance_valid(walker):
		_update_walker(delta)
		_update_camera(delta)
		return
	if player.get_meta("wrecked", false):
		_show_game_result("YOU LOST!", "Your car has been wrecked.")
		return
	_drive_player(delta)
	_update_camera(delta)
	_update_hud()
	for rival in opponents.duplicate():
		if is_instance_valid(rival) and not rival.get_meta("wrecked", false):
			_drive_ai(rival, delta)
	if not game_started:
		return
	if current_mode == "RACE" and not race_finished:
		_update_race_progress()
	elif current_mode == "DERBY" and derby_total_opponents > 0 and _count_live_opponents() == 0:
		_show_game_result("YOU WIN!", "Every opponent has been eliminated.")

func _build_scenery() -> void:
	# Large terrain backdrop gives the arena a horizon instead of an empty void.
	var terrain := MeshInstance3D.new()
	var terrain_mesh := PlaneMesh.new()
	terrain_mesh.size = Vector2(520, 520)
	terrain.mesh = terrain_mesh
	terrain.position.y = -0.48
	var terrain_mat := StandardMaterial3D.new()
	terrain_mat.albedo_color = Color(0.42, 0.48, 0.37)
	terrain_mat.roughness = 1.0
	terrain_mat.albedo_texture = _make_noise_texture(0.035, 4)
	terrain_mat.uv1_scale = Vector3(18, 18, 18)
	terrain.material_override = terrain_mat
	add_child(terrain)
	await get_tree().process_frame

	# Distant low hills frame the track.
	for i in 16:
		var angle := TAU * float(i) / 16.0
		var hill := MeshInstance3D.new()
		var hill_mesh := SphereMesh.new()
		hill_mesh.radial_segments = 12
		hill_mesh.rings = 6
		hill.mesh = hill_mesh
		hill.scale = Vector3(randf_range(13.0, 24.0), randf_range(7.0, 15.0), randf_range(12.0, 20.0))
		hill.position = Vector3(cos(angle) * 145.0, -2.0, sin(angle) * 145.0)
		var hill_mat := StandardMaterial3D.new()
		hill_mat.albedo_color = Color(0.20, 0.28, 0.20)
		hill_mat.roughness = 1.0
		hill.material_override = hill_mat
		add_child(hill)
		if i % 4 == 3:
			await get_tree().process_frame

	# Rows of seating, barriers and floodlights make the arena feel like a venue.
	var stand_mat := StandardMaterial3D.new()
	stand_mat.albedo_color = Color(0.20, 0.23, 0.27)
	var seat_mat := StandardMaterial3D.new()
	seat_mat.albedo_color = Color(0.55, 0.12, 0.075)
	for side in 4:
		for row in 5:
			var stand := MeshInstance3D.new()
			var stand_mesh := BoxMesh.new()
			stand_mesh.size = Vector3(40.0, 0.8, 1.5) if side < 2 else Vector3(1.5, 0.8, 40.0)
			stand.mesh = stand_mesh
			stand.material_override = stand_mat
			if side == 0: stand.position = Vector3(0, 1.4 + row * 0.9, -49.0 - row * 1.1)
			elif side == 1: stand.position = Vector3(0, 1.4 + row * 0.9, 49.0 + row * 1.1)
			elif side == 2: stand.position = Vector3(-49.0 - row * 1.1, 1.4 + row * 0.9, 0)
			else: stand.position = Vector3(49.0 + row * 1.1, 1.4 + row * 0.9, 0)
			add_child(stand)
		for post in 2:
			var pole := MeshInstance3D.new()
			var pole_mesh := CylinderMesh.new()
			pole_mesh.top_radius = 0.12
			pole_mesh.bottom_radius = 0.18
			pole_mesh.height = 13.0
			pole.mesh = pole_mesh
			var x := -29.0 if post == 0 else 29.0
			if side == 0: pole.position = Vector3(x, 6.5, -53.0)
			elif side == 1: pole.position = Vector3(x, 6.5, 53.0)
			elif side == 2: pole.position = Vector3(-53.0, 6.5, x)
			else: pole.position = Vector3(53.0, 6.5, x)
			pole.material_override = stand_mat
			add_child(pole)
			var lamp := OmniLight3D.new()
			lamp.position = pole.position + Vector3(0, 6.2, 0)
			lamp.light_color = Color(0.82, 0.88, 1.0)
			lamp.light_energy = 1.5
			lamp.omni_range = 28.0
			lamp.visible = false if OS.has_feature("mobile") else true
			add_child(lamp)
			_dynamic_lights.append(lamp)
		await get_tree().process_frame

	# Sparse trees on the outer landscape.
	for i in 34:
		var angle := randf() * TAU
		var radius := randf_range(78.0, 112.0)
		var x := cos(angle) * radius
		var z := sin(angle) * radius
		var trunk := MeshInstance3D.new()
		var trunk_mesh := CylinderMesh.new()
		trunk_mesh.top_radius = 0.22
		trunk_mesh.bottom_radius = 0.32
		trunk_mesh.height = 3.2
		trunk.mesh = trunk_mesh
		trunk.position = Vector3(x, 1.1, z)
		var trunk_mat := StandardMaterial3D.new()
		trunk_mat.albedo_color = Color(0.22, 0.15, 0.09)
		trunk.material_override = trunk_mat
		add_child(trunk)
		var crown := MeshInstance3D.new()
		var crown_mesh := SphereMesh.new()
		crown_mesh.radial_segments = 10
		crown_mesh.rings = 6
		crown.mesh = crown_mesh
		crown.scale = Vector3(2.0, 2.8, 2.0)
		crown.position = Vector3(x, 3.2, z)
		var crown_mat := StandardMaterial3D.new()
		crown_mat.albedo_color = Color(0.13, 0.25, 0.14)
		crown.material_override = crown_mat
		add_child(crown)
		if i % 4 == 3:
			await get_tree().process_frame

func _build_loading_screen() -> void:
	var loading_root := Control.new()
	loading_root.name = "LoadingScreen"
	loading_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen_layer.add_child(loading_root)
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.012, 0.016, 0.022, 0.96)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	loading_root.add_child(backdrop)
	var label := Label.new()
	label.name = "Status"
	label.text = "PREPARING GAME  ·  PLEASE WAIT"
	label.set_anchors_preset(Control.PRESET_CENTER)
	label.position = Vector2(-300, -24)
	label.size = Vector2(600, 48)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 25)
	label.add_theme_color_override("font_color", Color(0.88, 0.92, 0.96))
	loading_root.add_child(label)

func _build_free_drive_map() -> void:
	var ground := StaticBody3D.new()
	add_child(ground)
	var ground_mesh := MeshInstance3D.new()
	var ground_plane := PlaneMesh.new()
	ground_plane.size = Vector2(920, 920)
	ground_mesh.mesh = ground_plane
	ground_mesh.position.y = -0.42
	var ground_mat := StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.24, 0.29, 0.24)
	ground_mat.albedo_texture = _make_noise_texture(0.018, 5)
	ground_mat.uv1_scale = Vector3(55, 55, 55)
	ground_mat.roughness = 1.0
	ground_mesh.material_override = ground_mat
	ground.add_child(ground_mesh)
	var ground_shape := CollisionShape3D.new()
	var ground_box := BoxShape3D.new()
	ground_box.size = Vector3(920, 0.8, 920)
	ground_shape.shape = ground_box
	ground_shape.position.y = -0.4
	ground.add_child(ground_shape)
	var asphalt := StandardMaterial3D.new()
	asphalt.albedo_color = Color(0.16, 0.17, 0.18)
	asphalt.albedo_texture = _make_noise_texture(0.22, 5)
	asphalt.uv1_scale = Vector3(48, 48, 48)
	asphalt.roughness = 0.88
	asphalt.metallic = 0.04
	var concrete := StandardMaterial3D.new()
	concrete.albedo_color = Color(0.43, 0.45, 0.44)
	concrete.albedo_texture = _make_noise_texture(0.08, 3)
	concrete.uv1_scale = Vector3(18, 18, 18)

	# Varied painted concrete, warm stone, blue glass, terracotta and teal districts.
	var building_palette := [Color(0.68, 0.39, 0.24), Color(0.30, 0.48, 0.57), Color(0.72, 0.61, 0.39), Color(0.35, 0.52, 0.39), Color(0.52, 0.34, 0.48), Color(0.73, 0.72, 0.62), Color(0.24, 0.43, 0.42), Color(0.61, 0.43, 0.29)]
	var building_materials: Array[StandardMaterial3D] = []
	for color in building_palette:
		var building_material := StandardMaterial3D.new()
		building_material.albedo_color = color
		building_material.albedo_texture = _make_noise_texture(0.045, 3)
		building_material.uv1_scale = Vector3(5, 5, 5)
		building_material.roughness = 0.82
		building_materials.append(building_material)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.055, 0.105, 0.14)
	glass.metallic = 0.45
	glass.roughness = 0.2
	glass.emission_enabled = true
	glass.emission = Color(0.07, 0.10, 0.13)
	glass.emission_energy_multiplier = 0.16
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED

	var window_transforms: Array[Transform3D] = []
	var lane_transforms: Array[Transform3D] = []
	for grid in range(-4, 5):
		var road_x := MeshInstance3D.new()
		var road_x_mesh := PlaneMesh.new()
		road_x_mesh.size = Vector2(22, 900)
		road_x.mesh = road_x_mesh
		road_x.position = Vector3(grid * 100.0, 0.012, 0)
		road_x.material_override = asphalt
		add_child(road_x)
		var road_z := MeshInstance3D.new()
		var road_z_mesh := PlaneMesh.new()
		road_z_mesh.size = Vector2(900, 22)
		road_z.mesh = road_z_mesh
		road_z.position = Vector3(0, 0.013, grid * 100.0)
		road_z.material_override = asphalt
		add_child(road_z)
		for side in [-1.0, 1.0]:
			var walk_x := MeshInstance3D.new()
			var walk_x_mesh := PlaneMesh.new()
			walk_x_mesh.size = Vector2(5.5, 900)
			walk_x.mesh = walk_x_mesh
			walk_x.position = Vector3(grid * 100.0 + side * 14.0, 0.025, 0)
			walk_x.material_override = concrete
			add_child(walk_x)
			var walk_z := MeshInstance3D.new()
			var walk_z_mesh := PlaneMesh.new()
			walk_z_mesh.size = Vector2(900, 5.5)
			walk_z.mesh = walk_z_mesh
			walk_z.position = Vector3(0, 0.026, grid * 100.0 + side * 14.0)
			walk_z.material_override = concrete
			add_child(walk_z)
		for dash in range(-18, 19):
			lane_transforms.append(Transform3D(Basis(), Vector3(grid * 100.0, 0.04, dash * 24.0)))
		await get_tree().process_frame

	# All 333 lane dashes remain present, but render as one instanced draw.
	var lane_mesh := BoxMesh.new()
	lane_mesh.size = Vector3(0.18, 0.02, 7.0)
	var lane_multimesh := MultiMesh.new()
	lane_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	lane_multimesh.mesh = lane_mesh
	lane_multimesh.instance_count = lane_transforms.size()
	for i in range(lane_transforms.size()):
		lane_multimesh.set_instance_transform(i, lane_transforms[i])
	var lane_marks := MultiMeshInstance3D.new()
	lane_marks.multimesh = lane_multimesh
	var yellow := StandardMaterial3D.new()
	yellow.albedo_color = Color(0.86, 0.78, 0.48)
	lane_marks.material_override = yellow
	lane_marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lane_marks)
	for bx in range(-4, 4):
		for bz in range(-4, 4):
			if bx == 0 and bz == 0:
				continue
			var center := Vector3(bx * 100.0 + 50.0, 0, bz * 100.0 + 50.0)
			var district_style := posmod(bx * 3 + bz * 5 + 32, building_materials.size())
			_add_city_building(center, randf_range(28.0, 52.0), randf_range(12.0, 76.0), randf_range(28.0, 52.0), district_style, building_materials, glass, window_transforms)
			await get_tree().process_frame

	# Every window is retained; one instanced mesh replaces 63 separately built meshes.
	var window_quad := QuadMesh.new()
	window_quad.size = Vector2(2.0, 1.8)
	var window_batch := MultiMesh.new()
	window_batch.transform_format = MultiMesh.TRANSFORM_3D
	window_batch.mesh = window_quad
	window_batch.instance_count = window_transforms.size()
	for i in range(window_transforms.size()):
		window_batch.set_instance_transform(i, window_transforms[i])
	var all_windows := MultiMeshInstance3D.new()
	all_windows.multimesh = window_batch
	all_windows.material_override = glass
	all_windows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(all_windows)

	# Keep all 55 trees, using two instanced batches instead of 110 draw nodes.
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.14
	trunk_mesh.bottom_radius = 0.22
	trunk_mesh.height = 3.0
	var crown_mesh := SphereMesh.new()
	crown_mesh.radial_segments = 12
	crown_mesh.rings = 8
	var trunk_material := StandardMaterial3D.new()
	trunk_material.albedo_color = Color(0.20, 0.13, 0.075)
	var leaves_material := StandardMaterial3D.new()
	leaves_material.albedo_color = Color(0.12, 0.24, 0.12)
	var trunk_batch := MultiMesh.new()
	trunk_batch.transform_format = MultiMesh.TRANSFORM_3D
	trunk_batch.mesh = trunk_mesh
	trunk_batch.instance_count = 55
	var crown_batch := MultiMesh.new()
	crown_batch.transform_format = MultiMesh.TRANSFORM_3D
	crown_batch.mesh = crown_mesh
	crown_batch.instance_count = 55
	for i in range(55):
		var at := Vector3.ZERO
		var valid_tree_spot := false
		for attempt in range(40):
			var candidate := Vector3(randf_range(-420, 420), 0, randf_range(-420, 420))
			var road_x_distance := absf(fposmod(candidate.x + 50.0, 100.0) - 50.0)
			var road_z_distance := absf(fposmod(candidate.z + 50.0, 100.0) - 50.0)
			if road_x_distance > 20.0 and road_z_distance > 20.0:
				at = candidate
				valid_tree_spot = true
				break
		if not valid_tree_spot:
			continue
		trunk_batch.set_instance_transform(i, Transform3D(Basis(), at + Vector3(0, 1.5, 0)))
		crown_batch.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(2.0, 2.6, 2.0)), at + Vector3(0, 3.6, 0)))
		if i % 8 == 7:
			await get_tree().process_frame
	var trunks := MultiMeshInstance3D.new()
	trunks.multimesh = trunk_batch
	trunks.material_override = trunk_material
	add_child(trunks)
	var crowns := MultiMeshInstance3D.new()
	crowns.multimesh = crown_batch
	crowns.material_override = leaves_material
	add_child(crowns)

	# Reuse pole geometry/material while retaining every individual lamp and light.
	var lamp_pole_mesh := CylinderMesh.new()
	lamp_pole_mesh.top_radius = 0.06
	lamp_pole_mesh.bottom_radius = 0.12
	lamp_pole_mesh.height = 8.0
	var lamp_metal := StandardMaterial3D.new()
	lamp_metal.albedo_color = Color(0.10, 0.12, 0.14)
	lamp_metal.metallic = 0.82
	for i in range(32):
		_add_street_lamp(Vector3(randf_range(-400, 400), 0, randf_range(-400, 400)), lamp_pole_mesh, lamp_metal)
		if i % 4 == 3:
			await get_tree().process_frame
	await _build_city_traffic()
	await _build_city_pedestrians()
	await get_tree().process_frame

func _add_city_building(center: Vector3, width: float, height: float, depth: float, style: int, building_materials: Array[StandardMaterial3D], glass: StandardMaterial3D, window_transforms: Array[Transform3D]) -> void:
	var material: StandardMaterial3D = building_materials[posmod(style, building_materials.size())]
	var building := StaticBody3D.new()
	building.position = center + Vector3(0, height * 0.5, 0)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(width, height, depth)
	mesh.mesh = box
	mesh.material_override = material
	building.add_child(mesh)
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box.size
	collider.shape = shape
	building.add_child(collider)
	add_child(building)
	var floors := int(height / 3.5)
	for floor_index in range(maxi(1, floors)):
		var y := 2.0 + floor_index * 3.5
		for col in range(maxi(1, int(width / 5.0))):
			var x := -width * 0.5 + 2.5 + col * 5.0
			window_transforms.append(Transform3D(Basis(), Vector3(center.x + x, y, center.z - depth * 0.501)))
			window_transforms.append(Transform3D(Basis(), Vector3(center.x + x, y, center.z + depth * 0.501)))

func _build_city_traffic() -> void:
	# Lightweight moving traffic on the long north/south arterial roads.
	for lane_x in [-4.0, 4.0]:
		for i in range(8):
			var traffic := Node3D.new()
			traffic.position = Vector3(lane_x, 0.0, -390.0 + float(i) * 105.0)
			traffic.set_meta("traffic_speed", 8.0 + float((i * 7) % 9))
			var body := MeshInstance3D.new()
			var shape := BoxMesh.new()
			shape.size = Vector3(1.75, 0.62, 3.8)
			body.mesh = shape
			var paint := StandardMaterial3D.new()
			var colors := [Color(0.78, 0.12, 0.08), Color(0.08, 0.32, 0.68), Color(0.78, 0.68, 0.18), Color(0.78, 0.78, 0.74), Color(0.12, 0.48, 0.32)]
			paint.albedo_color = colors[(i + int(absf(lane_x))) % colors.size()]
			paint.metallic = 0.42
			paint.roughness = 0.28
			body.material_override = paint
			traffic.add_child(body)
			var cabin := MeshInstance3D.new()
			var cabin_mesh := BoxMesh.new()
			cabin_mesh.size = Vector3(1.45, 0.58, 1.85)
			cabin.mesh = cabin_mesh
			cabin.position = Vector3(0, 0.55, -0.05)
			var glass_mat := StandardMaterial3D.new()
			glass_mat.albedo_color = Color(0.035, 0.12, 0.19)
			glass_mat.metallic = 0.35
			glass_mat.roughness = 0.18
			cabin.material_override = glass_mat
			traffic.add_child(cabin)
			add_child(traffic)
			traffic_vehicles.append(traffic)
		await get_tree().process_frame

func _update_city_traffic(delta: float) -> void:
	for traffic in traffic_vehicles:
		if not is_instance_valid(traffic):
			continue
		traffic.position.z += float(traffic.get_meta("traffic_speed", 10.0)) * delta
		if traffic.position.z > 455.0:
			traffic.position.z = -455.0

func _build_city_pedestrians() -> void:
	var clothing := [Color(0.75, 0.18, 0.12), Color(0.10, 0.32, 0.72), Color(0.86, 0.62, 0.16), Color(0.12, 0.48, 0.30), Color(0.48, 0.22, 0.60)]
	for i in range(28):
		var person := Node3D.new()
		var horizontal := i % 2 == 0
		var street := float((i % 7) - 3) * 100.0
		person.position = Vector3(street + 14.0, 0.0, randf_range(-390.0, 390.0)) if horizontal else Vector3(randf_range(-390.0, 390.0), 0.0, street + 14.0)
		person.set_meta("walk_axis", Vector3(0, 0, 1) if horizontal else Vector3(1, 0, 0))
		person.set_meta("walk_speed", randf_range(0.65, 1.15))
		person.set_meta("walk_phase", randf() * TAU)
		var torso := MeshInstance3D.new()
		var torso_mesh := CapsuleMesh.new()
		torso_mesh.radius = 0.20
		torso_mesh.height = 0.78
		torso.mesh = torso_mesh
		var outfit := StandardMaterial3D.new()
		outfit.albedo_color = clothing[i % clothing.size()]
		torso.material_override = outfit
		torso.position.y = 0.92
		person.add_child(torso)
		var head := MeshInstance3D.new()
		var head_mesh := SphereMesh.new()
		head_mesh.radius = 0.16
		head_mesh.height = 0.32
		head.mesh = head_mesh
		var skin := StandardMaterial3D.new()
		skin.albedo_color = [Color(0.72,0.48,0.32), Color(0.48,0.30,0.20), Color(0.88,0.68,0.52)][i % 3]
		head.material_override = skin
		head.position.y = 1.48
		person.add_child(head)
		add_child(person)
		pedestrians.append(person)
		await get_tree().process_frame

func _update_pedestrians(delta: float) -> void:
	for person in pedestrians:
		if not is_instance_valid(person):
			continue
		var axis: Vector3 = person.get_meta("walk_axis", Vector3.FORWARD)
		person.position += axis * float(person.get_meta("walk_speed", 0.8)) * delta
		person.set_meta("walk_phase", float(person.get_meta("walk_phase", 0.0)) + delta * 5.0)
		var torso := person.get_child(0) as MeshInstance3D
		if is_instance_valid(torso):
			torso.rotation.x = sin(float(person.get_meta("walk_phase", 0.0))) * 0.08
		if absf(person.position.x) > 445.0 or absf(person.position.z) > 445.0:
			person.position.x = clampf(person.position.x, -440.0, 440.0)
			person.position.z = clampf(person.position.z, -440.0, 440.0)

func _add_city_tree(at: Vector3) -> void:
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.14
	trunk_mesh.bottom_radius = 0.22
	trunk_mesh.height = 3.0
	trunk.mesh = trunk_mesh
	trunk.position = at + Vector3(0, 1.5, 0)
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.20, 0.13, 0.075)
	trunk.material_override = bark
	add_child(trunk)
	var crown := MeshInstance3D.new()
	var crown_mesh := SphereMesh.new()
	crown_mesh.radial_segments = 12
	crown_mesh.rings = 8
	crown.mesh = crown_mesh
	crown.scale = Vector3(2.0, 2.6, 2.0)
	crown.position = at + Vector3(0, 3.6, 0)
	var leaves := StandardMaterial3D.new()
	leaves.albedo_color = Color(0.12, 0.24, 0.12)
	crown.material_override = leaves
	add_child(crown)

func _add_street_lamp(at: Vector3, mesh: CylinderMesh, metal: StandardMaterial3D) -> void:
	var pole := MeshInstance3D.new()
	pole.mesh = mesh
	pole.position = at + Vector3(0, 4, 0)
	pole.material_override = metal
	add_child(pole)
	var lamp := OmniLight3D.new()
	lamp.position = at + Vector3(0.7, 7.7, 0)
	lamp.light_color = Color(0.78, 0.86, 1.0)
	lamp.light_energy = 0.8
	lamp.omni_range = 13.0
	lamp.visible = false if OS.has_feature("mobile") else true
	add_child(lamp)
	_dynamic_lights.append(lamp)

func _make_noise_texture(frequency: float, octaves: int) -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = frequency
	noise.fractal_octaves = octaves
	noise.fractal_gain = 0.48
	var texture := NoiseTexture2D.new()
	texture.width = 256
	texture.height = 256
	texture.seamless = true
	texture.noise = noise
	return texture

func _build_world() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.12, 0.27, 0.43)
	sky_material.sky_horizon_color = Color(0.72, 0.78, 0.82)
	sky_material.ground_bottom_color = Color(0.12, 0.16, 0.13)
	sky_material.ground_horizon_color = Color(0.48, 0.52, 0.46)
	sky.sky_material = sky_material
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.92
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssr_enabled = not OS.has_feature("mobile")
	env.ssr_max_steps = 48
	env.ssr_fade_in = 0.12
	env.ssr_fade_out = 0.35
	env.ssao_enabled = true
	env.ssao_radius = 2.2
	env.ssao_intensity = 1.15
	env.ssao_power = 1.35
	env.ssil_enabled = not OS.has_feature("mobile")
	env.ssil_radius = 4.0
	env.ssil_intensity = 0.65
	env.tonemap_exposure = 1.08
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.10
	env.fog_enabled = not OS.has_feature("mobile")
	env.fog_light_color = Color(0.54, 0.63, 0.72)
	env.fog_density = 0.0012
	env.fog_sky_affect = 0.22
	env.glow_enabled = not OS.has_feature("mobile")
	env.glow_intensity = 0.34
	env.glow_bloom = 0.10
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_energy = 1.42
	sun.shadow_enabled = not OS.has_feature("mobile")
	sun.directional_shadow_max_distance = 150.0
	sun.shadow_bias = 0.035
	sun.shadow_normal_bias = 1.6
	add_child(sun)

	if current_mode == "FREE DRIVE":
		_set_loading_status("GENERATING CITY  ·  PLEASE WAIT")
		await _build_free_drive_map()
		return

	_set_loading_status("BUILDING ARENA SCENERY")
	await _build_scenery()

	var floor_body := StaticBody3D.new()
	floor_body.name = "DirtArena"
	add_child(floor_body)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(ARENA_SIZE, ARENA_SIZE)
	floor_mesh.mesh = plane
	var dirt := StandardMaterial3D.new()
	dirt.albedo_color = Color(0.58, 0.43, 0.29)
	dirt.roughness = 0.96
	dirt.albedo_texture = _make_noise_texture(0.075, 5)
	dirt.uv1_scale = Vector3(22, 22, 22)
	floor_mesh.material_override = dirt
	floor_body.add_child(floor_mesh)
	var floor_shape := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(ARENA_SIZE, 0.8, ARENA_SIZE)
	floor_shape.shape = floor_box
	floor_shape.position.y = -0.4
	floor_body.add_child(floor_shape)

	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.23, 0.25, 0.27)
	for i in 4:
		var wall := StaticBody3D.new()
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(ARENA_SIZE, 2.4, 1.2) if i < 2 else Vector3(1.2, 2.4, ARENA_SIZE)
		mesh.mesh = box
		mesh.material_override = wall_mat
		wall.add_child(mesh)
		var shape := CollisionShape3D.new()
		var collider := BoxShape3D.new()
		collider.size = box.size
		shape.shape = collider
		wall.add_child(shape)
		if i == 0: wall.position = Vector3(0, 1.2, -ARENA_SIZE / 2)
		elif i == 1: wall.position = Vector3(0, 1.2, ARENA_SIZE / 2)
		elif i == 2: wall.position = Vector3(-ARENA_SIZE / 2, 1.2, 0)
		else: wall.position = Vector3(ARENA_SIZE / 2, 1.2, 0)
		add_child(wall)

	for p in [Vector3(-15, 0.6, -12), Vector3(15, 0.6, -12), Vector3(-15, 0.6, 12), Vector3(15, 0.6, 12)]:
		var obstacle := StaticBody3D.new()
		var mesh := MeshInstance3D.new()
		var block := BoxMesh.new()
		block.size = Vector3(7, 1.2, 2.0)
		mesh.mesh = block
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.38, 0.39, 0.38)
		mesh.material_override = mat
		obstacle.add_child(mesh)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = block.size
		cs.shape = bs
		obstacle.add_child(cs)
		obstacle.position = p
		add_child(obstacle)

func _make_car(car_name: String, paint: Color, at: Vector3, is_player: bool, car_index: int = 0, parent: Node = null) -> RigidBody3D:
	var profile_index := clampi(car_index, 0, CAR_CATALOG.size() - 1)
	var profile: Dictionary = CAR_CATALOG[profile_index]
	var car_width := float(profile["width"])
	var car_length := float(profile["length"])
	var cabin_width := float(profile["cabin_width"])
	var cabin_length := float(profile["cabin_length"])
	var cabin_height := float(profile["cabin_height"])
	var car := RigidBody3D.new()
	car.name = car_name
	car.mass = float(profile["mass"])
	car.gravity_scale = 1.0
	car.linear_damp = 0.20
	car.angular_damp = 0.85
	car.continuous_cd = true
	car.position = at
	car.contact_monitor = true
	car.max_contacts_reported = 12
	car.collision_layer = 1
	car.collision_mask = 1
	if parent == null:
		add_child(car)
	else:
		parent.add_child(car)

	var body_mesh := MeshInstance3D.new()
	body_mesh.mesh = _create_body_shell(car_width, car_length, profile_index)
	var paint_material := StandardMaterial3D.new()
	paint_material.albedo_color = paint
	paint_material.albedo_texture = _make_noise_texture(0.16, 3)
	paint_material.uv1_scale = Vector3(2.5, 2.5, 2.5)
	paint_material.metallic = 0.68
	paint_material.roughness = 0.23
	paint_material.clearcoat_enabled = true
	paint_material.clearcoat = 0.78
	paint_material.clearcoat_roughness = 0.18
	paint_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	body_mesh.material_override = paint_material
	body_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	car.add_child(body_mesh)
	var shell_arrays: Array = body_mesh.mesh.surface_get_arrays(0)
	var shell_vertices: PackedVector3Array = shell_arrays[Mesh.ARRAY_VERTEX]
	car.set_meta("body_mesh", body_mesh)
	var upgrade_levels := _get_upgrade_levels(profile_index) if is_player else {"engine": 0, "handling": 0, "armor": 0}
	var engine_level := int(upgrade_levels.get("engine", 0))
	var handling_level := int(upgrade_levels.get("handling", 0))
	var armor_level := int(upgrade_levels.get("armor", 0))
	var upgraded_durability := float(profile["durability"]) * (1.0 + float(armor_level) * 0.14)
	car.set_meta("durability", upgraded_durability)
	car.set_meta("max_durability", upgraded_durability)
	car.set_meta("last_hit_time", -10.0)
	car.set_meta("wrecked", false)
	car.set_meta("top_speed", float(profile["max_speed"]) + float(engine_level) * 1.5)
	car.set_meta("acceleration", float(profile["acceleration"]) + float(engine_level) * 1.25)
	car.set_meta("handling", float(profile["handling"]) + float(handling_level) * 0.20)
	car.set_meta("car_index", profile_index)
	car.set_meta("shell_vertices", shell_vertices.duplicate())
	car.set_meta("smoke_created", false)
	car.set_meta("fire_created", false)

	# Smooth hood, rear deck and rounded cabin give each tier a different silhouette.
	_add_ellipsoid_panel(car, Vector3(0, 0.80, -car_length * 0.29), Vector3(car_width * 0.47, 0.17, car_length * 0.25), paint, 0.65, true)
	_add_ellipsoid_panel(car, Vector3(0, 0.78, car_length * 0.31), Vector3(car_width * 0.46, 0.15, car_length * 0.21), paint, 0.65, true)
	# Integrated cabin shell and connected roof pillars replace the floating cap.
	# Keep the cabin open so dashboard, seats, driver and glazing remain visible from cockpit view.
	_add_car_panel(car, Vector3(0, 0.91, -0.06), Vector3(cabin_width * 0.94, 0.10, cabin_length * 0.92), Color(0.035, 0.045, 0.055), 0.36)
	_add_car_panel(car, Vector3(0, 1.11 + cabin_height * 0.70, -0.06), Vector3(cabin_width * 0.88, 0.105, cabin_length * 0.78), paint, 0.72)
	for side in [-1.0, 1.0]:
		for z in [-cabin_length * 0.39, cabin_length * 0.39]:
			_add_car_panel(car, Vector3(side * cabin_width * 0.46, 1.04, z - 0.06), Vector3(0.075, cabin_height * 1.25, 0.085), paint.darkened(0.12), 0.62)
	# Cockpit detail: dashboard, seats, console and a visible steering wheel.
	var interior_dark := Color(0.075, 0.085, 0.095)
	_add_car_panel(car, Vector3(0, 0.91, -0.13), Vector3(cabin_width * 0.82, 0.12, cabin_length * 0.78), interior_dark, 0.22)
	_add_car_panel(car, Vector3(0, 1.02, -cabin_length * 0.37), Vector3(cabin_width * 0.86, 0.18, 0.16), Color(0.12, 0.14, 0.16), 0.28)
	for seat_x in [-cabin_width * 0.23, cabin_width * 0.23]:
		_add_ellipsoid_panel(car, Vector3(seat_x, 0.98, 0.12), Vector3(0.27, 0.13, 0.34), Color(0.12, 0.075, 0.055), 0.12, true)
		_add_car_panel(car, Vector3(seat_x, 1.18, 0.30), Vector3(0.48, 0.48, 0.15), Color(0.10, 0.065, 0.05), 0.12)
	_add_car_panel(car, Vector3(0, 0.98, 0.05), Vector3(0.12, 0.12, 0.62), Color(0.10, 0.11, 0.12), 0.55)
	var steering_wheel := MeshInstance3D.new()
	var steering_mesh := TorusMesh.new()
	steering_mesh.inner_radius = 0.16
	steering_mesh.outer_radius = 0.205
	steering_wheel.mesh = steering_mesh
	steering_wheel.position = Vector3(-cabin_width * 0.25, 1.13, -cabin_length * 0.34)
	steering_wheel.rotation_degrees.x = 68
	var wheel_mat := StandardMaterial3D.new()
	wheel_mat.albedo_color = Color(0.025, 0.028, 0.03)
	wheel_mat.roughness = 0.42
	steering_wheel.material_override = wheel_mat
	car.add_child(steering_wheel)
	# Driver forearms and hands sit on the wheel for the cockpit camera.
	var skin_tone := _get_player_skin_color() if is_player else SKIN_COLORS[2]
	for hand_side in [-1.0, 1.0]:
		var sleeve := MeshInstance3D.new()
		var sleeve_mesh := CapsuleMesh.new()
		sleeve_mesh.radius = 0.075
		sleeve_mesh.height = 0.48
		sleeve.mesh = sleeve_mesh
		sleeve.position = Vector3(hand_side * 0.20 - cabin_width * 0.12, 1.12, -cabin_length * 0.23)
		sleeve.rotation_degrees.z = hand_side * 52.0
		var sleeve_mat := StandardMaterial3D.new()
		sleeve_mat.albedo_color = Color(0.10, 0.15, 0.20)
		sleeve_mat.roughness = 0.86
		sleeve.material_override = sleeve_mat
		car.add_child(sleeve)
		_add_ellipsoid_panel(car, Vector3(hand_side * 0.30 - cabin_width * 0.12, 1.15, -cabin_length * 0.31), Vector3(0.10, 0.075, 0.09), skin_tone, 0.0, false)
	for side in [-1.0, 1.0]:
		_add_ellipsoid_panel(car, Vector3(side * car_width * 0.48, 0.64, 0.0), Vector3(0.085, 0.14, car_length * 0.34), Color(0.10, 0.12, 0.14), 0.72, true)
		_add_ellipsoid_panel(car, Vector3(side * car_width * 0.33, 0.77, -car_length * 0.48), Vector3(0.22, 0.09, 0.055), Color(0.84, 0.92, 1.0), 0.15, false, true)
		_add_ellipsoid_panel(car, Vector3(side * car_width * 0.33, 0.77, car_length * 0.48), Vector3(0.22, 0.085, 0.055), Color(0.90, 0.035, 0.018), 0.15, false, true)

	for x in [-car_width * 0.51, car_width * 0.51]:
		for z in [-car_length * 0.32, car_length * 0.32]:
			var wheel := MeshInstance3D.new()
			var tire := CylinderMesh.new()
			tire.radial_segments = 40
			tire.top_radius = 0.39
			tire.bottom_radius = 0.39
			tire.height = 0.30
			wheel.mesh = tire
			wheel.rotation_degrees.z = 90
			wheel.position = Vector3(x, 0.42, z)
			var rubber := StandardMaterial3D.new()
			rubber.albedo_color = Color(0.025, 0.027, 0.03)
			rubber.roughness = 0.96
			wheel.material_override = rubber
			car.add_child(wheel)
			# Sidewall lettering bands and subtle tread ribs improve close-up wheel detail.
			var sidewall := MeshInstance3D.new()
			var sidewall_mesh := TorusMesh.new()
			sidewall_mesh.inner_radius = 0.335
			sidewall_mesh.outer_radius = 0.385
			sidewall.mesh = sidewall_mesh
			sidewall.rotation_degrees.z = 90
			sidewall.position = Vector3(x * 1.006, 0.42, z)
			sidewall.material_override = rubber
			car.add_child(sidewall)
			var hub := MeshInstance3D.new()
			var hub_mesh := CylinderMesh.new()
			hub_mesh.radial_segments = 40
			hub_mesh.top_radius = 0.19
			hub_mesh.bottom_radius = 0.19
			hub_mesh.height = 0.31
			hub.mesh = hub_mesh
			hub.rotation_degrees.z = 90
			hub.position = Vector3(x, 0.42, z)
			var hub_mat := StandardMaterial3D.new()
			hub_mat.albedo_color = _get_rim_color(profile_index)
			hub_mat.metallic = 0.94
			hub_mat.roughness = 0.22
			hub.material_override = hub_mat
			car.add_child(hub)
			var center_cap := MeshInstance3D.new()
			var cap_mesh := CylinderMesh.new()
			cap_mesh.top_radius = 0.075
			cap_mesh.bottom_radius = 0.075
			cap_mesh.height = 0.325
			center_cap.mesh = cap_mesh
			center_cap.rotation_degrees.z = 90
			center_cap.position = Vector3(x * 1.008, 0.42, z)
			var cap_mat := StandardMaterial3D.new()
			cap_mat.albedo_color = Color(0.82, 0.84, 0.86)
			cap_mat.metallic = 0.96
			cap_mat.roughness = 0.16
			center_cap.material_override = cap_mat
			car.add_child(center_cap)
			for spoke_index in range(10):
				var spoke := MeshInstance3D.new()
				var spoke_mesh := BoxMesh.new()
				spoke_mesh.size = Vector3(0.035, 0.25, 0.045)
				spoke.mesh = spoke_mesh
				spoke.position = Vector3(x * 1.006, 0.42, z)
				spoke.rotation.x = TAU * float(spoke_index) / 10.0
				var spoke_mat := StandardMaterial3D.new()
				spoke_mat.albedo_color = _get_rim_color(profile_index).lightened(0.16)
				spoke_mat.metallic = 0.96
				spoke_mat.roughness = 0.18
				spoke.material_override = spoke_mat
				car.add_child(spoke)
	# Grille, intake, mirrors, door seams and aerodynamic trim.
	var dark_trim := Color(0.025, 0.032, 0.04)
	_add_car_panel(car, Vector3(0, 0.59, -car_length * 0.525), Vector3(car_width * 0.48, 0.19, 0.07), dark_trim, 0.45)
	_add_car_panel(car, Vector3(0, 0.48, -car_length * 0.54), Vector3(car_width * 0.72, 0.09, 0.12), Color(0.10, 0.12, 0.14), 0.85)
	_add_car_panel(car, Vector3(0, 0.50, car_length * 0.535), Vector3(car_width * 0.72, 0.09, 0.12), Color(0.10, 0.12, 0.14), 0.85)
	for side in [-1.0, 1.0]:
		_add_car_panel(car, Vector3(side * car_width * 0.52, 1.02, -0.30), Vector3(0.20, 0.10, 0.16), paint, 0.65)
		_add_car_panel(car, Vector3(side * car_width * 0.53, 0.96, -0.30), Vector3(0.11, 0.08, 0.10), dark_trim, 0.82)
		_add_car_panel(car, Vector3(side * car_width * 0.505, 0.78, 0.02), Vector3(0.035, 0.025, 0.42), dark_trim, 0.75)
	# Dark glass inserts, window seals and side-number plates give the shell a more finished silhouette.
	var glass_material := StandardMaterial3D.new()
	glass_material.albedo_color = Color(0.12, 0.22, 0.28, 0.34)
	glass_material.metallic = 0.72
	glass_material.roughness = 0.075
	glass_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# Windscreen and rear glass are seated into the roofline rather than hovering above it.
	var windshield := MeshInstance3D.new()
	var windshield_mesh := BoxMesh.new()
	windshield_mesh.size = Vector3(cabin_width * 0.82, 0.025, cabin_height * 0.72)
	windshield.mesh = windshield_mesh
	windshield.position = Vector3(0, 1.27, -cabin_length * 0.405)
	windshield.rotation_degrees.x = -28
	windshield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	windshield.material_override = glass_material
	car.add_child(windshield)
	var rear_glass := MeshInstance3D.new()
	var rear_glass_mesh := BoxMesh.new()
	rear_glass_mesh.size = Vector3(cabin_width * 0.80, 0.025, cabin_height * 0.65)
	rear_glass.mesh = rear_glass_mesh
	rear_glass.position = Vector3(0, 1.20, cabin_length * 0.36)
	rear_glass.rotation_degrees.x = 28
	rear_glass.material_override = glass_material
	car.add_child(rear_glass)
	for side in [-1.0, 1.0]:
		var side_window := MeshInstance3D.new()
		var window_mesh := BoxMesh.new()
		window_mesh.size = Vector3(0.018, cabin_height * 0.48, cabin_length * 0.58)
		side_window.mesh = window_mesh
		side_window.position = Vector3(side * (cabin_width * 0.465), 1.13, -0.06)
		side_window.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		side_window.material_override = glass_material
		car.add_child(side_window)
		_add_car_panel(car, Vector3(side * car_width * 0.505, 0.72, 0.0), Vector3(0.028, 0.028, 0.62), Color(0.76, 0.79, 0.82), 0.82)
		_add_car_panel(car, Vector3(side * car_width * 0.505, 0.74, -0.02), Vector3(0.032, 0.20, 0.36), Color(0.10, 0.12, 0.14), 0.45)
	# Grille mesh, lower air intakes, exhausts and door hardware add scale cues.
	for grille_bar in range(7):
		_add_car_panel(car, Vector3(-car_width * 0.19 + grille_bar * car_width * 0.063, 0.59, -car_length * 0.546), Vector3(0.025, 0.115, 0.018), Color(0.34, 0.39, 0.43), 0.88)
	for side in [-1.0, 1.0]:
		_add_car_panel(car, Vector3(side * car_width * 0.48, 0.58, -car_length * 0.49), Vector3(0.10, 0.075, 0.18), dark_trim, 0.62)
		_add_car_panel(car, Vector3(side * car_width * 0.48, 0.68, car_length * 0.49), Vector3(0.10, 0.075, 0.18), dark_trim, 0.62)
		_add_car_panel(car, Vector3(side * car_width * 0.505, 0.88, 0.0), Vector3(0.035, 0.035, 0.12), Color(0.76, 0.79, 0.82), 0.82)
		_add_car_panel(car, Vector3(side * car_width * 0.505, 0.90, -0.02), Vector3(0.038, 0.12, 0.12), dark_trim, 0.45)
	for vent in range(4):
		_add_car_panel(car, Vector3(-0.31 + vent * 0.205, 0.93, -car_length * 0.29), Vector3(0.075, 0.02, 0.38), dark_trim, 0.62)
	# Body kits are applied per vehicle and saved per player-owned car.
	# Unique trim accents per body class: pickups get bed rails, sports cars get splitters.
	if profile_index == 9:
		_add_car_panel(car, Vector3(0, 0.92, car_length * 0.34), Vector3(car_width * 0.78, 0.06, car_length * 0.24), dark_trim, 0.58)
		for side in [-1.0, 1.0]:
			_add_car_panel(car, Vector3(side * car_width * 0.40, 1.08, car_length * 0.34), Vector3(0.06, 0.18, car_length * 0.28), paint.darkened(0.12), 0.42)
	elif profile_index in [3, 4, 5, 10, 11]:
		_add_car_panel(car, Vector3(0, 0.51, -car_length * 0.56), Vector3(car_width * 0.94, 0.10, 0.32), dark_trim, 0.82)
		_add_car_panel(car, Vector3(0, 0.64, car_length * 0.48), Vector3(car_width * 0.72, 0.05, 0.16), dark_trim, 0.88)
	var body_kit := _get_kit_index(profile_index)
	if body_kit == 1:
		_add_car_panel(car, Vector3(0, 0.43, -car_length * 0.54), Vector3(car_width * 0.92, 0.08, 0.34), Color(0.035, 0.045, 0.055), 0.86)
		_add_car_panel(car, Vector3(0, 1.13, car_length * 0.43), Vector3(car_width * 0.80, 0.06, 0.10), paint, 0.72)
		_add_car_panel(car, Vector3(0, 1.34, car_length * 0.43), Vector3(0.08, 0.24, 0.08), Color(0.12, 0.14, 0.16), 0.8)
	elif body_kit == 2:
		_add_car_panel(car, Vector3(0, 0.48, -car_length * 0.56), Vector3(car_width * 1.08, 0.22, 0.26), Color(0.11, 0.13, 0.15), 0.92)
		_add_car_panel(car, Vector3(0, 0.48, car_length * 0.56), Vector3(car_width * 1.08, 0.22, 0.26), Color(0.11, 0.13, 0.15), 0.92)
		for side in [-1.0, 1.0]:
			_add_car_panel(car, Vector3(side * car_width * 0.48, 1.31, 0.04), Vector3(0.075, 0.075, cabin_length * 0.88), Color(0.14, 0.16, 0.18), 0.88)
	if str(profile.get("class", "")).contains("SUPERCAR") or str(profile.get("class", "")).contains("HYPER"):
		_add_car_panel(car, Vector3(0, 0.76, car_length * 0.48), Vector3(car_width * 0.72, 0.07, 0.12), dark_trim, 0.88)
		_add_car_panel(car, Vector3(0, 1.16, car_length * 0.37), Vector3(car_width * 0.62, 0.06, 0.08), dark_trim, 0.86)


	# Optional bolt-on accessories are individually selectable and saved per car.
	var accessory := _get_accessory_index(profile_index)
	match accessory:
		1:
			for side in [-1.0, 1.0]:
				_add_car_panel(car, Vector3(side * cabin_width * 0.39, 1.49 + cabin_height * 0.68, -0.05), Vector3(0.055, 0.055, cabin_length * 0.92), dark_trim, 0.82)
			for z in [-cabin_length * 0.35, cabin_length * 0.35]:
				_add_car_panel(car, Vector3(0, 1.49 + cabin_height * 0.68, z - 0.05), Vector3(cabin_width * 0.82, 0.055, 0.055), dark_trim, 0.82)
		2:
			_add_car_panel(car, Vector3(0, 1.18, car_length * 0.49), Vector3(car_width * 0.82, 0.10, 0.20), dark_trim, 0.88)
			for side in [-1.0, 1.0]:
				_add_car_panel(car, Vector3(side * car_width * 0.29, 1.02, car_length * 0.47), Vector3(0.08, 0.28, 0.08), dark_trim, 0.82)
		3:
			_add_car_panel(car, Vector3(0, 0.66, -car_length * 0.56), Vector3(car_width * 0.94, 0.28, 0.16), Color(0.20, 0.23, 0.25), 0.88)
			for side in [-1.0, 1.0]:
				_add_car_panel(car, Vector3(side * car_width * 0.40, 0.79, -car_length * 0.53), Vector3(0.10, 0.38, 0.12), Color(0.20, 0.23, 0.25), 0.88)
		4:
			_add_car_panel(car, Vector3(0, 0.98, -car_length * 0.26), Vector3(car_width * 0.25, 0.12, car_length * 0.18), dark_trim, 0.62)
		5:
			for side in [-1.0, 1.0]:
				_add_car_panel(car, Vector3(side * car_width * 0.55, 0.48, 0.02), Vector3(0.12, 0.10, car_length * 0.48), Color(0.20, 0.23, 0.25), 0.86)
	# Three overlapping crumple zones let the physical collision volume shorten on impact.
	var crumple_zones: Array[CollisionShape3D] = []
	for zone_index in range(3):
		var collision := CollisionShape3D.new()
		var zone_shape := BoxShape3D.new()
		zone_shape.size = Vector3(car_width + 0.12, 0.92, car_length * 0.40)
		collision.shape = zone_shape
		collision.position = Vector3(0, 0.68, (zone_index - 1) * car_length * 0.30)
		car.add_child(collision)
		crumple_zones.append(collision)
	car.set_meta("crumple_zones", crumple_zones)
	_add_car_panel(car, Vector3(0, 0.44, -car_length * 0.51), Vector3(car_width + 0.18, 0.16, 0.20), Color(0.16, 0.18, 0.20), 0.82)
	_add_car_panel(car, Vector3(0, 0.44, car_length * 0.51), Vector3(car_width + 0.18, 0.16, 0.20), Color(0.16, 0.18, 0.20), 0.82)
	car.body_entered.connect(_on_car_collision.bind(car))
	return car

func _create_body_shell(width: float, length: float, profile_index: int = 0) -> ArrayMesh:
	# Higher-density, profile-specific shell: hatchbacks, sedans, pickups and low sports cars no longer share one silhouette.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var longitudinal := 64
	var perimeter := 8
	var rings: Array[PackedVector3Array] = []
	for slice in range(longitudinal + 1):
		var t := float(slice) / float(longitudinal)
		var z := lerpf(-length * 0.5, length * 0.5, t)
		var end_taper := 0.87 + 0.13 * sin(PI * t)
		var half := width * 0.5 * end_taper
		var roof_profile := 0.0
		match profile_index:
			0: roof_profile = -0.035 * absf(t - 0.50) * 2.0
			1, 2, 6, 7: roof_profile = 0.025 * sin(PI * t)
			3, 4, 5, 10, 11: roof_profile = 0.075 * sin(PI * clampf((t - 0.18) / 0.64, 0.0, 1.0))
			8: roof_profile = -0.09
			9: roof_profile = 0.055 if t > 0.60 else 0.0
		var top := 0.86 - absf(t - 0.5) * 0.16 + roof_profile
		rings.append(PackedVector3Array([
			Vector3(-half * 0.92, 0.46, z), Vector3(half * 0.92, 0.46, z),
			Vector3(half, 0.60, z), Vector3(half * 0.96, 0.77, z),
			Vector3(half * 0.76, top, z), Vector3(-half * 0.76, top, z),
			Vector3(-half * 0.96, 0.77, z), Vector3(-half, 0.60, z)
		]))
	for slice in range(longitudinal):
		for edge in range(perimeter):
			var nxt := (edge + 1) % perimeter
			_add_quad(st, rings[slice][edge], rings[slice][nxt], rings[slice + 1][nxt], rings[slice + 1][edge])
	st.generate_normals()
	return st.commit()

func _add_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)
	st.add_vertex(a)
	st.add_vertex(c)
	st.add_vertex(d)

func _add_ellipsoid_panel(car: RigidBody3D, at: Vector3, dimensions: Vector3, color: Color, metallic: float, deformable: bool = false, emissive: bool = false) -> void:
	var part := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radial_segments = 24
	sphere.rings = 12
	part.mesh = sphere
	part.position = at
	part.scale = dimensions
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = 0.28 if metallic > 0.3 else 0.48
	if emissive:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 1.1
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	part.set_meta("deformable", deformable)
	car.add_child(part)

func _build_player() -> void:
	var profile: Dictionary = CAR_CATALOG[selected_car_index]
	player = _make_car("Player", _get_car_paint(selected_car_index), Vector3(0, 1.5, 20), true, selected_car_index)
	player.freeze = false

func _build_opponents() -> void:
	var derby_starts := [Vector3(-18, 1.5, -12), Vector3(18, 1.5, -14), Vector3(-22, 1.5, 8), Vector3(22, 1.5, 10), Vector3(0, 1.5, -25)]
	var race_starts := [Vector3(-7, 1.5, 22), Vector3(7, 1.5, 22), Vector3(-12, 1.5, 30), Vector3(12, 1.5, 30), Vector3(0, 1.5, 38)]
	var starts := race_starts if current_mode == "RACE" else derby_starts
	for i in range(starts.size()):
		var profile_index := (i + 1) % CAR_CATALOG.size()
		var profile: Dictionary = CAR_CATALOG[profile_index]
		var rival := _make_car("Rival_%d" % i, profile["paint"], starts[i], false, profile_index)
		rival.rotation.y = 0.0 if current_mode == "RACE" else randf_range(-PI, PI)
		rival.set_meta("race_checkpoint", 0)
		rival.set_meta("race_lap", 1)
		rival.set_meta("race_finished", false)
		opponents.append(rival)
		await get_tree().process_frame
	derby_total_opponents = opponents.size()

func _drive_player(delta: float) -> void:
	if not is_instance_valid(player) or player.get_meta("wrecked", false):
		return
	var forward := -player.global_transform.basis.z
	var speed := player.linear_velocity.dot(forward)
	var throttle := 0.0
	if touch_accel or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		throttle += 1.0
	if touch_reverse or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		throttle -= 1.0
	var acceleration := float(player.get_meta("acceleration", ACCELERATION))
	player.apply_central_force(forward * throttle * acceleration * player.mass)
	var steer := steer_axis
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		steer -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		steer += 1.0
	steer = clampf(steer, -1.0, 1.0)
	var speed_factor := clampf(absf(speed) / 7.0, 0.20, 1.0)
	var travel_direction := -1.0 if speed < -0.2 else 1.0
	var handling := float(player.get_meta("handling", STEER_RATE))
	var high_speed_steer_limit := lerpf(1.0, 0.42, clampf(absf(speed) / maxf(1.0, float(player.get_meta("top_speed", MAX_SPEED))), 0.0, 1.0))
	var desired_yaw_rate := -steer * travel_direction * handling * speed_factor * high_speed_steer_limit
	_apply_tire_physics(player, delta)
	player.angular_velocity.y = move_toward(player.angular_velocity.y, desired_yaw_rate, STEER_ACCEL * delta)
	var max_speed := float(player.get_meta("top_speed", MAX_SPEED))
	if speed > max_speed:
		player.linear_velocity -= forward * (speed - max_speed)
	if speed < -11.0:
		player.linear_velocity -= forward * (speed + 11.0)
	if player.global_position.y < -8:
		player.global_position = Vector3(0, 2, 18)
		player.linear_velocity = Vector3.ZERO
		player.angular_velocity = Vector3.ZERO

func _drive_ai(car: RigidBody3D, delta: float) -> void:
	if car.get_meta("wrecked", false) or not is_instance_valid(player):
		return
	var target: Vector3
	if current_mode == "RACE":
		var index := int(car.get_meta("race_checkpoint", 0))
		target = race_points[index]
		if car.global_position.distance_to(target) < 10.0:
			index += 1
			if index >= race_points.size():
				index = 0
				var lap := int(car.get_meta("race_lap", 1)) + 1
				car.set_meta("race_lap", lap)
				if lap > race_total_laps:
					car.set_meta("race_finished", true)
					race_ai_finished = true
					if not race_finished:
						race_finished = true
						_show_game_result("YOU LOST!", "An opponent reached the finish line first.")
					return
			car.set_meta("race_checkpoint", index)
			target = race_points[index]
	else:
		target = player.global_position + player.linear_velocity * 0.38
	var desired := target - car.global_position
	desired.y = 0.0
	if desired.length() < 0.1:
		return
	var avoidance := Vector3.ZERO
	if OS.has_feature("mobile"):
		var refresh_in := float(car.get_meta("avoidance_refresh", 0.0)) - delta
		if refresh_in <= 0.0:
			avoidance = _ai_raycast_avoidance(car)
			car.set_meta("avoidance_cache", avoidance)
			car.set_meta("avoidance_refresh", 0.12)
		else:
			avoidance = car.get_meta("avoidance_cache", Vector3.ZERO)
			car.set_meta("avoidance_refresh", refresh_in)
	else:
		avoidance = _ai_raycast_avoidance(car)
	if current_mode == "DERBY":
		if car.global_position.distance_to(player.global_position) < 18.0:
			desired = player.global_position + player.linear_velocity * 0.5 - car.global_position
		desired += avoidance
	elif current_mode == "RACE":
		desired += avoidance * 0.65
	else:
		desired += avoidance
	var local_target := car.global_transform.basis.inverse() * desired.normalized()
	var angle := atan2(local_target.x, -local_target.z)
	var steer_input := clampf(angle / 0.78, -1.0, 1.0)
	var forward_speed := car.linear_velocity.dot(-car.global_transform.basis.z)
	var travel_direction := -1.0 if forward_speed < -0.2 else 1.0
	var yaw_target := -steer_input * AI_STEER_RATE * travel_direction
	car.angular_velocity.y = move_toward(car.angular_velocity.y, yaw_target, AI_STEER_ACCEL * delta)
	var speed := car.linear_velocity.length()
	var top_speed := minf(29.0, float(car.get_meta("top_speed", 32.0)) * 0.82)
	var stuck_time: float = float(car.get_meta("stuck_time", 0.0))
	if speed < 1.4 and desired.length() > 9.0:
		stuck_time += delta
	else:
		stuck_time = maxf(0.0, stuck_time - delta * 1.6)
	car.set_meta("stuck_time", stuck_time)
	var throttle := 1.0
	if absf(angle) > 1.55:
		throttle = 0.25
	elif absf(angle) > 1.0:
		throttle = 0.58
	if stuck_time > 2.0 and stuck_time < 2.9:
		throttle = -0.8
	if stuck_time > 3.25:
		car.set_meta("stuck_time", 0.0)
		car.angular_velocity.y += -signf(angle) * 0.85
	car.apply_central_force(-car.global_transform.basis.z * car.mass * float(car.get_meta("acceleration", 22.0)) * 0.9 * throttle)
	_apply_tire_physics(car, delta)
	if speed > top_speed:
		car.linear_velocity = car.linear_velocity.normalized() * top_speed
	if car.global_position.y < -8:
		car.global_position = Vector3(randf_range(-18, 18), 2, randf_range(-18, 18))
		car.linear_velocity = Vector3.ZERO
		car.angular_velocity = Vector3.ZERO

func _apply_tire_physics(car: RigidBody3D, delta: float) -> void:
	# Four-wheel grip approximation: lateral tire force resists sliding while
	# aerodynamic drag and downforce scale naturally with road speed.
	if not is_instance_valid(car) or car.get_meta("wrecked", false):
		return
	var velocity := car.linear_velocity
	var flat_velocity := Vector3(velocity.x, 0.0, velocity.z)
	var speed := flat_velocity.length()
	if speed < 0.05:
		return
	var right := car.global_transform.basis.x.normalized()
	var lateral_speed := flat_velocity.dot(right)
	var grip_multiplier := 1.18
	if current_mode == "DERBY":
		grip_multiplier = 0.92
	elif current_mode == "RACE":
		grip_multiplier = 1.24
	var max_lateral_force := car.mass * 9.81 * grip_multiplier
	var requested_lateral_force := absf(lateral_speed) * car.mass * 4.2
	var lateral_force := minf(requested_lateral_force, max_lateral_force)
	car.apply_central_force(-right * signf(lateral_speed) * lateral_force)
	var aerodynamic_drag := flat_velocity * speed * 0.42
	car.apply_central_force(-aerodynamic_drag)
	var downforce := minf(speed * speed * 0.55, 8000.0)
	car.apply_central_force(Vector3.DOWN * downforce)

func _ai_raycast_avoidance(car: RigidBody3D) -> Vector3:
	var result := Vector3.ZERO
	var space := get_world_3d().direct_space_state
	var forward: Vector3 = -car.global_transform.basis.z
	var right: Vector3 = car.global_transform.basis.x
	var origin: Vector3 = car.global_position + Vector3(0, 0.38, 0)
	var excluded: Array[RID] = [car.get_rid()]
	if is_instance_valid(player):
		excluded.append(player.get_rid())
	for rival in opponents:
		if is_instance_valid(rival):
			excluded.append(rival.get_rid())
	var left_distance := 13.0
	var right_distance := 13.0
	for side in [-1.0, 1.0]:
		var direction: Vector3 = (forward + right * side * 0.5).normalized()
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origin, origin + direction * 13.0)
		query.exclude = excluded
		var hit: Dictionary = space.intersect_ray(query)
		if not hit.is_empty():
			var distance: float = origin.distance_to(hit.position)
			if side < 0.0:
				left_distance = distance
			else:
				right_distance = distance
	if left_distance < 13.0 and right_distance < 13.0:
		result += right * (1.0 if left_distance < right_distance else -1.0) * 8.0
	elif left_distance < 13.0:
		result += right * 8.0 * clampf((13.0 - left_distance) / 13.0, 0.0, 1.0)
	elif right_distance < 13.0:
		result -= right * 8.0 * clampf((13.0 - right_distance) / 13.0, 0.0, 1.0)
	return result

func _build_camera() -> void:
	camera_rig = Node3D.new()
	add_child(camera_rig)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 4.2, 8.5)
	camera.rotation_degrees = Vector3(-13, 0, 0)
	camera.current = true
	camera.fov = 72
	chase_camera = camera
	camera_rig.add_child(camera)
	interior_camera = Camera3D.new()
	interior_camera.position = Vector3(-0.25, 1.48, -0.35)
	interior_camera.rotation_degrees = Vector3(-2, 0, 0)
	interior_camera.fov = 82
	interior_camera.current = false
	player.add_child(interior_camera)

func _update_camera(delta: float) -> void:
	if walking_mode and is_instance_valid(walker):
		var walk_forward := -camera_rig.global_transform.basis.z
		walk_forward.y = 0.0
		walk_forward = walk_forward.normalized()
		var target_camera := walker.global_position - walk_forward * 4.8 + Vector3(0, 2.5, 0)
		camera_rig.global_position = camera_rig.global_position.lerp(target_camera, 1.0 - exp(-5.0 * delta))
		camera_rig.look_at(walker.global_position + Vector3(0, 1.0, 0), Vector3.UP)
		return
	var velocity := Vector3(player.linear_velocity.x, 0.0, player.linear_velocity.z)
	var speed := velocity.length()
	var forward := -player.global_transform.basis.z
	var reversing := player.linear_velocity.dot(forward) < -1.2
	if interior_view:
		if is_instance_valid(interior_camera):
			interior_camera.current = true
			interior_camera.rotation = Vector3(interior_look_pitch, interior_look_yaw, 0.0)
		return
	if is_instance_valid(chase_camera):
		chase_camera.current = true
	var follow_direction := -forward if reversing else forward
	var distance := 8.5 + clampf(speed * 0.045, 0.0, 3.0)
	var desired := player.global_position - follow_direction * distance + Vector3(0, 4.2 + clampf(speed * 0.012, 0.0, 0.8), 0)
	camera_rig.global_position = camera_rig.global_position.lerp(desired, 1.0 - exp(-4.8 * delta))
	camera_rig.look_at(player.global_position + Vector3(0, 0.95, 0) + follow_direction * 2.0, Vector3.UP)
	if is_instance_valid(chase_camera):
		chase_camera.fov = lerpf(chase_camera.fov, 70.0 + clampf(speed * 0.24, 0.0, 8.0), 1.0 - exp(-2.8 * delta))
		var target_roll := clampf(-player.angular_velocity.y * 0.025, -0.08, 0.08)
		chase_camera.rotation.z = lerpf(chase_camera.rotation.z, target_roll, 1.0 - exp(-4.0 * delta))


func _toggle_walking_mode() -> void:
	if not is_instance_valid(player):
		return
	walking_mode = not walking_mode
	interior_view = false
	if walking_mode:
		walker = CharacterBody3D.new()
		walker.name = "PlayerOnFoot"
		walker.position = player.global_position + player.global_transform.basis.x * 2.2 + Vector3(0, 0.1, 0)
		var capsule := CapsuleMesh.new()
		capsule.radius = 0.34
		capsule.height = 1.72
		var body := MeshInstance3D.new()
		body.mesh = capsule
		var person_mat := StandardMaterial3D.new()
		person_mat.albedo_color = Color(0.16, 0.22, 0.28)
		person_mat.roughness = 0.88
		body.material_override = person_mat
		body.position.y = 0.86
		walker.add_child(body)
		var collider := CollisionShape3D.new()
		var shape := CapsuleShape3D.new()
		shape.radius = 0.34
		shape.height = 1.72
		collider.shape = shape
		collider.position.y = 0.86
		walker.add_child(collider)
		add_child(walker)
		player.freeze = true
		player.linear_velocity = Vector3.ZERO
		player.angular_velocity = Vector3.ZERO
		if is_instance_valid(interior_camera): interior_camera.current = false
		if is_instance_valid(chase_camera): chase_camera.current = true
		if game_ui_layer:
			for child in game_ui_layer.get_children():
				if child is Button and child.text == "LEAVE CAR": child.text = "ENTER CAR"
	else:
		if is_instance_valid(walker): walker.queue_free()
		walker = null
		player.freeze = false
		if game_ui_layer:
			for child in game_ui_layer.get_children():
				if child is Button and child.text == "ENTER CAR": child.text = "LEAVE CAR"
	walk_axis = Vector2.ZERO
	touch_points.clear()
	_log_diagnostic("On foot: %s" % str(walking_mode))

func _update_walker(delta: float) -> void:
	if not is_instance_valid(walker): return
	var axis := walk_axis
	axis.y += float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
	axis.y -= float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	axis.x += float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))
	axis.x -= float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	axis = axis.limit_length(1.0)
	var view_forward := -camera_rig.global_transform.basis.z if is_instance_valid(camera_rig) else Vector3.FORWARD
	view_forward.y = 0.0
	view_forward = view_forward.normalized()
	var view_right := view_forward.cross(Vector3.UP).normalized()
	var direction := (view_right * axis.x + view_forward * -axis.y).normalized()
	walker.velocity.x = direction.x * 4.2
	walker.velocity.z = direction.z * 4.2
	if not walker.is_on_floor(): walker.velocity.y -= 18.0 * delta
	else: walker.velocity.y = -0.2
	walker.move_and_slide()

func _toggle_camera_view() -> void:
	if walking_mode: return
	if not interior_view:
		interior_look_yaw = 0.0
		interior_look_pitch = -0.035
	interior_view = not interior_view
	if is_instance_valid(interior_camera):
		interior_camera.current = interior_view
	if is_instance_valid(chase_camera):
		chase_camera.current = not interior_view
	_log_diagnostic("Camera: view=%s" % ("INTERIOR" if interior_view else "CHASE"))

func _count_live_opponents() -> int:
	var active := 0
	for rival in opponents:
		if is_instance_valid(rival) and not rival.get_meta("wrecked", false):
			active += 1
	return active

func _update_opponent_counter() -> void:
	if not is_instance_valid(opponent_corner_label):
		return
	var remaining := _count_live_opponents()
	opponent_corner_label.text = "OPPONENTS LEFT\n%d / %d" % [remaining, derby_total_opponents]

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 2
	game_ui_layer = layer
	add_child(layer)
	var panel := ColorRect.new()
	panel.color = Color(0.025, 0.03, 0.035, 0.72)
	panel.position = Vector2(18, 18)
	panel.size = Vector2(285, 142)
	layer.add_child(panel)

	hud = Label.new()
	hud.position = Vector2(32, 22)
	hud.add_theme_font_size_override("font_size", 22)
	hud.text = current_mode
	layer.add_child(hud)
	speed_label = Label.new()
	speed_label.position = Vector2(32, 53)
	speed_label.add_theme_font_size_override("font_size", 20)
	layer.add_child(speed_label)
	health_label = Label.new()
	health_label.position = Vector2(32, 81)
	health_label.add_theme_font_size_override("font_size", 17)
	layer.add_child(health_label)
	count_label = Label.new()
	count_label.position = Vector2(32, 108)
	count_label.add_theme_font_size_override("font_size", 16)
	layer.add_child(count_label)
	if current_mode == "DERBY":
		var counter_panel := ColorRect.new()
		counter_panel.color = Color(0.025, 0.03, 0.035, 0.76)
		counter_panel.position = Vector2(1000, 88)
		counter_panel.size = Vector2(250, 76)
		layer.add_child(counter_panel)
		opponent_corner_label = Label.new()
		opponent_corner_label.position = Vector2(1010, 94)
		opponent_corner_label.size = Vector2(230, 62)
		opponent_corner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		opponent_corner_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		opponent_corner_label.add_theme_font_size_override("font_size", 22)
		opponent_corner_label.add_theme_color_override("font_color", Color(0.96, 0.84, 0.57))
		layer.add_child(opponent_corner_label)
		_update_opponent_counter()

	_add_touch_hint(layer, "◀", Vector2(28, 565), Vector2(125, 110))
	_add_touch_hint(layer, "▶", Vector2(165, 565), Vector2(125, 110))
	_add_pedal(layer, "REVERSE", "▼", Vector2(880, 555), Vector2(150, 135))
	_add_pedal(layer, "ACCELERATE", "▲", Vector2(1055, 535), Vector2(170, 155))
	var view_button := Button.new()
	view_button.text = "INTERIOR / EXTERIOR"
	view_button.position = Vector2(835, 20)
	view_button.size = Vector2(205, 48)
	view_button.pressed.connect(_toggle_camera_view)
	layer.add_child(view_button)
	var walk_button := Button.new()
	walk_button.text = "LEAVE CAR"
	walk_button.position = Vector2(835, 76)
	walk_button.size = Vector2(205, 48)
	walk_button.pressed.connect(_toggle_walking_mode)
	layer.add_child(walk_button)
	var exit_button := Button.new()
	exit_button.text = "EXIT TO MENU"
	exit_button.position = Vector2(1050, 20)
	exit_button.size = Vector2(190, 48)
	exit_button.pressed.connect(_return_to_main_menu)
	exit_button.focus_mode = Control.FOCUS_ALL
	layer.add_child(exit_button)

func _add_touch_hint(parent: CanvasLayer, caption: String, pos: Vector2, dimensions: Vector2) -> void:
	var panel := Panel.new()
	panel.position = pos
	panel.size = dimensions
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.045, 0.055, 0.72)
	style.border_color = Color(0.72, 0.76, 0.8, 0.7)
	style.set_border_width_all(2)
	style.set_corner_radius_all(18)
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	var label := Label.new()
	label.text = caption
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 30)
	label.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	panel.add_child(label)

func _add_pedal(parent: CanvasLayer, caption: String, arrow: String, pos: Vector2, dimensions: Vector2) -> void:
	var pedal := Button.new()
	pedal.position = pos
	pedal.size = dimensions
	pedal.text = arrow + "\n" + caption
	pedal.focus_mode = Control.FOCUS_NONE
	pedal.add_theme_font_size_override("font_size", 21)
	pedal.add_theme_color_override("font_color", Color(0.92, 0.95, 0.98))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.10, 0.13, 0.17, 0.92)
	normal.border_color = Color(0.68, 0.73, 0.79, 0.95)
	normal.set_border_width_all(3)
	normal.corner_radius_top_left = 22
	normal.corner_radius_top_right = 22
	normal.corner_radius_bottom_left = 8
	normal.corner_radius_bottom_right = 8
	normal.shadow_color = Color(0, 0, 0, 0.55)
	normal.shadow_size = 8
	normal.shadow_offset = Vector2(0, 5)
	pedal.add_theme_stylebox_override("normal", normal)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.22, 0.28, 0.34, 0.98)
	pressed.border_color = Color(0.9, 0.93, 0.97, 1.0)
	pedal.add_theme_stylebox_override("pressed", pressed)
	parent.add_child(pedal)

func _update_hud() -> void:
	var speed := int(absf(player.linear_velocity.dot(-player.global_transform.basis.z)) * 3.6)
	speed_label.text = "SPEED   %d km/h" % speed
	health = float(player.get_meta("durability", 100.0))
	var max_health := maxf(1.0, float(player.get_meta("max_durability", 100.0)))
	health_label.text = "DURABILITY   %d%%" % int(health / max_health * 100.0)
	if current_mode == "RACE":
		count_label.text = "LAP   %d / %d   CHECKPOINT %d/%d" % [race_lap, race_total_laps, race_checkpoint + 1, race_points.size()]
	else:
		count_label.text = "ELIMINATED   %d / %d" % [derby_total_opponents - _count_live_opponents(), derby_total_opponents]
		_update_opponent_counter()
	hud.text = current_mode

func _add_car_panel(car: RigidBody3D, at: Vector3, dimensions: Vector3, color: Color, metallic: float, emissive: bool = false) -> void:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	part.mesh = mesh
	part.position = at
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = 0.34 if metallic > 0.2 else 0.52
	if emissive:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 0.7
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	car.add_child(part)

func _build_race_route() -> void:
	race_points.clear()
	race_points = [Vector3(0, 1.0, 27), Vector3(24, 1.0, 18), Vector3(28, 1.0, -8), Vector3(16, 1.0, -27), Vector3(-12, 1.0, -28), Vector3(-28, 1.0, -10), Vector3(-25, 1.0, 17), Vector3(-10, 1.0, 27)]
	race_checkpoint = 0
	race_lap = 1
	race_finished = false
	race_ai_checkpoint.clear()
	var road_mat := StandardMaterial3D.new()
	road_mat.albedo_color = Color(0.09, 0.105, 0.115)
	road_mat.albedo_texture = _make_noise_texture(0.10, 4)
	road_mat.uv1_scale = Vector3(18, 18, 18)
	road_mat.roughness = 0.94
	for i in range(race_points.size()):
		var a := race_points[i]
		var b := race_points[(i + 1) % race_points.size()]
		var direction: Vector3 = b - a
		var road := MeshInstance3D.new()
		var road_mesh := PlaneMesh.new()
		road_mesh.size = Vector2(13.0, direction.length() + 6.0)
		road.mesh = road_mesh
		road.position = (a + b) * 0.5 + Vector3(0, -0.94, 0)
		road.rotation.y = atan2(direction.x, direction.z)
		road.material_override = road_mat
		add_child(road)
	for point in race_points:
		var marker := MeshInstance3D.new()
		var ring := CylinderMesh.new()
		ring.top_radius = 2.0
		ring.bottom_radius = 2.0
		ring.height = 0.18
		marker.mesh = ring
		marker.position = point + Vector3(0, 0.1, 0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.95, 0.62, 0.08)
		mat.emission_enabled = true
		mat.emission = Color(0.7, 0.28, 0.015)
		marker.material_override = mat
		add_child(marker)

func _update_race_progress() -> void:
	if race_points.is_empty():
		return
	if player.global_position.distance_to(race_points[race_checkpoint]) < 8.0:
		race_checkpoint += 1
		if race_checkpoint >= race_points.size():
			race_checkpoint = 0
			race_lap += 1
			if race_lap > race_total_laps:
				race_finished = true
				var ai_won := false
				for rival in opponents:
					if is_instance_valid(rival) and rival.get_meta("race_finished", false):
						ai_won = true
				_show_game_result("YOU LOST!" if ai_won else "YOU WIN!", "The race is over. Return to the title screen or race again.")

func _show_game_result(result_title: String, message: String) -> void:
	_log_diagnostic("Game result: %s | mode=%s | elapsed=%.2f | hits=%d" % [result_title, current_mode, elapsed, hits])
	if game_result_shown:
		return
	game_result_shown = true
	game_started = false
	var result_detail := message
	if result_title == "YOU WIN!" and (current_mode == "DERBY" or current_mode == "RACE") and not reward_paid_this_event:
		wallet += 5000
		reward_paid_this_event = true
		_save_progress()
		result_detail += "\n\nREWARD  +$5,000     CASH  $%s" % _format_cash(wallet)
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen_layer.add_child(overlay)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.78)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(shade)
	var panel := Panel.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-310, -185)
	panel.size = Vector2(620, 370)
	overlay.add_child(panel)
	var heading := Label.new()
	heading.text = result_title
	heading.position = Vector2(35, 48)
	heading.size = Vector2(550, 70)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 48)
	panel.add_child(heading)
	var detail := Label.new()
	detail.text = result_detail
	detail.position = Vector2(40, 126)
	detail.size = Vector2(540, 105)
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.add_theme_font_size_override("font_size", 18)
	panel.add_child(detail)
	var menu_button := Button.new()
	menu_button.text = "RETURN TO TITLE"
	menu_button.position = Vector2(70, 260)
	menu_button.size = Vector2(215, 55)
	menu_button.pressed.connect(_return_to_main_menu)
	panel.add_child(menu_button)
	var retry := Button.new()
	retry.text = "PLAY AGAIN"
	retry.position = Vector2(335, 260)
	retry.size = Vector2(215, 55)
	retry.pressed.connect(_restart_current_mode)
	panel.add_child(retry)
	menu_button.grab_focus.call_deferred()

func _restart_current_mode() -> void:
	var mode := current_mode
	_start_game(mode)

func _on_car_collision(other: Node, car: RigidBody3D) -> void:
	if car.get_meta("wrecked", false) or not is_instance_valid(other):
		return
	var now := elapsed
	if other is RigidBody3D and other != car and other.has_meta("durability"):
		var rival := other as RigidBody3D
		var relative_speed: float = (car.linear_velocity - rival.linear_velocity).length()
		if relative_speed < 6.0:
			return
		if now - float(car.get_meta("last_hit_time", -10.0)) > 0.38:
			car.set_meta("last_hit_time", now)
			_apply_car_damage(car, _impact_damage(relative_speed, 5.5), rival.global_position)
		if not rival.get_meta("wrecked", false) and now - float(rival.get_meta("last_hit_time", -10.0)) > 0.38:
			rival.set_meta("last_hit_time", now)
			_apply_car_damage(rival, _impact_damage(relative_speed, 5.5), car.global_position)
	else:
		var impact_speed := car.linear_velocity.length()
		if impact_speed < 8.0 or now - float(car.get_meta("last_hit_time", -10.0)) < 0.38:
			return
		car.set_meta("last_hit_time", now)
		var impact_point := car.global_position + car.linear_velocity.normalized() * 1.4
		_apply_car_damage(car, _impact_damage(impact_speed, 7.5), impact_point)

func _impact_damage(speed: float, threshold: float) -> float:
	return clampf(pow(maxf(0.0, speed - threshold), 1.32) * 0.58, 0.0, 34.0)

func _apply_car_damage(car: RigidBody3D, amount: float, impact_from: Vector3) -> void:
	var durability := maxf(0.0, float(car.get_meta("durability", 100.0)) - amount)
	car.set_meta("durability", durability)
	var body_mesh := car.get_meta("body_mesh") as MeshInstance3D
	var profile: Dictionary = CAR_CATALOG[clampi(int(car.get_meta("car_index", 0)), 0, CAR_CATALOG.size() - 1)]
	var half_width := float(profile["width"]) * 0.5
	var half_length := float(profile["length"]) * 0.5
	var local_hit := car.to_local(impact_from)
	var impact_direction := Vector3(local_hit.x, 0.0, local_hit.z)
	if impact_direction.length() < 0.35:
		impact_direction = Vector3(0, 0, -1)
	impact_direction = impact_direction.normalized()
	var hit_center := Vector3(clampf(local_hit.x, -half_width, half_width), 0.70, clampf(local_hit.z, -half_length, half_length))
	var dent_depth := clampf(amount * 0.014, 0.035, 0.46)
	# Collapse the nearest front, cabin or rear collision zone as the shell buckles.
	var zones: Array = car.get_meta("crumple_zones", [])
	if zones.size() == 3:
		var zone_index := 0 if local_hit.z < -half_length * 0.18 else (2 if local_hit.z > half_length * 0.18 else 1)
		var zone := zones[zone_index] as CollisionShape3D
		var zone_box := zone.shape as BoxShape3D
		var collapse := minf(amount * 0.0028, zone_box.size.z * 0.28)
		zone_box.size.z = maxf(0.65, zone_box.size.z - collapse)
		zone.position.z -= signf(local_hit.z) * collapse * 0.18
	# Rebuild the shell mesh with a localized inward dent around the impact point.
	if is_instance_valid(body_mesh) and body_mesh.mesh != null and body_mesh.mesh.get_surface_count() > 0:
		var arrays: Array = body_mesh.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var rebuilt := SurfaceTool.new()
		rebuilt.begin(Mesh.PRIMITIVE_TRIANGLES)
		for vertex in vertices:
			var radius := Vector2(vertex.x - hit_center.x, vertex.z - hit_center.z).length()
			var falloff := exp(-radius * radius / 1.35)
			var push := dent_depth * falloff
			var deformed := vertex - impact_direction * push
			deformed.y -= push * 0.32
			rebuilt.add_vertex(deformed)
		rebuilt.generate_normals()
		body_mesh.mesh = rebuilt.commit()
	# Hood, rear deck and side panels buckle independently around the impact.
	for child in car.get_children():
		if child is MeshInstance3D and child != body_mesh and child.get_meta("deformable", false):
			var panel: MeshInstance3D = child
			var offset: Vector3 = panel.position - hit_center
			var distance: float = Vector2(offset.x, offset.z).length()
			var influence: float = exp(-distance * distance / 2.2)
			if influence > 0.06:
				panel.position -= impact_direction * dent_depth * influence * 0.72
				panel.position.y = maxf(0.36, panel.position.y - dent_depth * influence * 0.16)
				panel.rotation.z += signf(-impact_direction.x) * dent_depth * influence * 0.20
				panel.scale *= Vector3(1.0 - dent_depth * influence * 0.12, 1.0 - dent_depth * influence * 0.08, 1.0 - dent_depth * influence * 0.10)
	if durability <= float(car.get_meta("max_durability", 100.0)) * 0.62 and not car.get_meta("smoke_created", false):
		_create_engine_smoke(car)
	if durability <= float(car.get_meta("max_durability", 100.0)) * 0.28 and not car.get_meta("fire_created", false):
		_create_engine_fire(car)
	if durability <= 0.0:
		_destroy_car(car)

func _create_engine_smoke(car: RigidBody3D) -> void:
	car.set_meta("smoke_created", true)
	var smoke := CPUParticles3D.new()
	smoke.name = "EngineSmoke"
	smoke.amount = 42
	smoke.lifetime = 3.6
	smoke.emitting = true
	smoke.direction = Vector3.UP
	smoke.spread = 18.0
	smoke.gravity = Vector3(0, 0.8, 0)
	smoke.initial_velocity_min = 0.25
	smoke.initial_velocity_max = 1.4
	smoke.scale_amount_min = 0.25
	smoke.scale_amount_max = 0.9
	smoke.color = Color(0.13, 0.14, 0.15, 0.66)
	var puff := SphereMesh.new()
	puff.radius = 0.22
	puff.height = 0.44
	smoke.mesh = puff
	var smoke_material := StandardMaterial3D.new()
	smoke_material.albedo_color = Color(0.13, 0.14, 0.15, 0.72)
	smoke_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke_material.roughness = 1.0
	smoke.material_override = smoke_material
	smoke.position = Vector3(0, 1.02, 0.62)
	car.add_child(smoke)

func _create_engine_fire(car: RigidBody3D) -> void:
	car.set_meta("fire_created", true)
	var flame := CPUParticles3D.new()
	flame.name = "EngineFlames"
	flame.amount = 24
	flame.lifetime = 0.72
	flame.emitting = true
	flame.direction = Vector3.UP
	flame.spread = 22.0
	flame.gravity = Vector3(0, 1.4, 0)
	flame.initial_velocity_min = 0.35
	flame.initial_velocity_max = 2.3
	flame.scale_amount_min = 0.13
	flame.scale_amount_max = 0.42
	flame.color = Color(1.0, 0.22, 0.025, 0.88)
	var flame_mesh := SphereMesh.new()
	flame_mesh.radius = 0.18
	flame_mesh.height = 0.36
	flame.mesh = flame_mesh
	var flame_material := StandardMaterial3D.new()
	flame_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame_material.albedo_color = Color(1.0, 0.20, 0.015)
	flame_material.emission_enabled = true
	flame_material.emission = Color(1.0, 0.12, 0.005)
	flame_material.emission_energy_multiplier = 2.2
	flame.material_override = flame_material
	flame.position = Vector3(0, 0.90, 0.62)
	car.add_child(flame)
	var fire_light := OmniLight3D.new()
	fire_light.light_color = Color(1.0, 0.24, 0.035)
	fire_light.light_energy = 1.2
	fire_light.omni_range = 5.0
	fire_light.position = Vector3(0, 1.0, 0.55)
	car.add_child(fire_light)

func _destroy_car(car: RigidBody3D) -> void:
	if car.get_meta("wrecked", false):
		return
	car.set_meta("wrecked", true)
	car.set_meta("durability", 0.0)
	car.freeze = true
	var wreck_mat := StandardMaterial3D.new()
	wreck_mat.albedo_color = Color(0.075, 0.068, 0.062)
	wreck_mat.metallic = 0.12
	wreck_mat.roughness = 0.98
	for child in car.get_children():
		if child is MeshInstance3D:
			child.material_override = wreck_mat
	var smoke_burst := CPUParticles3D.new()
	smoke_burst.name = "WreckSmoke"
	smoke_burst.amount = 58
	smoke_burst.one_shot = true
	smoke_burst.explosiveness = 0.92
	smoke_burst.lifetime = 4.6
	smoke_burst.emitting = true
	smoke_burst.direction = Vector3.UP
	smoke_burst.spread = 28.0
	smoke_burst.gravity = Vector3(0, 1.2, 0)
	smoke_burst.initial_velocity_min = 1.0
	smoke_burst.initial_velocity_max = 3.6
	smoke_burst.scale_amount_min = 0.65
	smoke_burst.scale_amount_max = 1.65
	smoke_burst.color = Color(0.105, 0.095, 0.085, 0.82)
	var smoke_mesh := SphereMesh.new()
	smoke_mesh.radius = 0.42
	smoke_mesh.height = 0.84
	smoke_burst.mesh = smoke_mesh
	var wreck_smoke_material := StandardMaterial3D.new()
	wreck_smoke_material.albedo_color = Color(0.11, 0.10, 0.09, 0.78)
	wreck_smoke_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wreck_smoke_material.roughness = 1.0
	smoke_burst.material_override = wreck_smoke_material
	smoke_burst.position = Vector3(0, 0.85, 0)
	car.add_child(smoke_burst)
	var fire_burst := CPUParticles3D.new()
	fire_burst.name = "WreckFireBurst"
	fire_burst.amount = 34
	fire_burst.one_shot = true
	fire_burst.explosiveness = 1.0
	fire_burst.lifetime = 0.72
	fire_burst.emitting = true
	fire_burst.direction = Vector3.UP
	fire_burst.spread = 180.0
	fire_burst.gravity = Vector3(0, -5.0, 0)
	fire_burst.initial_velocity_min = 3.5
	fire_burst.initial_velocity_max = 9.0
	fire_burst.scale_amount_min = 0.15
	fire_burst.scale_amount_max = 0.46
	fire_burst.color = Color(1.0, 0.25, 0.025, 0.92)
	var fire_mesh := SphereMesh.new()
	fire_mesh.radius = 0.13
	fire_mesh.height = 0.26
	fire_burst.mesh = fire_mesh
	var wreck_fire_material := StandardMaterial3D.new()
	wreck_fire_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wreck_fire_material.albedo_color = Color(1.0, 0.16, 0.01)
	wreck_fire_material.emission_enabled = true
	wreck_fire_material.emission = Color(1.0, 0.12, 0.005)
	wreck_fire_material.emission_energy_multiplier = 2.6
	fire_burst.material_override = wreck_fire_material
	fire_burst.position.y = 0.65
	car.add_child(fire_burst)
	var sparks := CPUParticles3D.new()
	sparks.name = "WreckSparks"
	sparks.amount = 22
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.lifetime = 0.68
	sparks.emitting = true
	sparks.direction = Vector3.UP
	sparks.spread = 180.0
	sparks.gravity = Vector3(0, -10.0, 0)
	sparks.initial_velocity_min = 7.0
	sparks.initial_velocity_max = 15.0
	sparks.scale_amount_min = 0.45
	sparks.scale_amount_max = 0.95
	sparks.color = Color(1.0, 0.65, 0.16, 1.0)
	var spark_mesh := BoxMesh.new()
	spark_mesh.size = Vector3(0.045, 0.045, 0.20)
	sparks.mesh = spark_mesh
	var spark_material := StandardMaterial3D.new()
	spark_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_material.albedo_color = Color(1.0, 0.64, 0.12)
	spark_material.emission_enabled = true
	spark_material.emission = Color(1.0, 0.42, 0.05)
	spark_material.emission_energy_multiplier = 1.8
	sparks.material_override = spark_material
	sparks.position.y = 0.65
	car.add_child(sparks)
	var flash := OmniLight3D.new()
	flash.light_color = Color(1.0, 0.20, 0.025)
	flash.light_energy = 7.0
	flash.omni_range = 12.0
	flash.position.y = 1.0
	car.add_child(flash)
	var tween := create_tween()
	tween.tween_property(flash, "light_energy", 0.0, 0.72)
	tween.tween_callback(flash.queue_free)
	if car in opponents:
		opponents.erase(car)
		_update_opponent_counter()
