extends Node3D

const ARENA_SIZE := 74.0
const MAX_SPEED := 34.0
const ACCELERATION := 25.0
const STEER_RATE := 2.2

var player: RigidBody3D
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
var screen_layer: CanvasLayer
var game_started := false
var current_mode := "DERBY"
var race_points: Array[Vector3] = []
var race_checkpoint := 0
var race_lap := 1
var race_total_laps := 3
var race_finished := false
var race_ai_checkpoint: Dictionary = {}

func _ready() -> void:
	_build_intro()

func _input(event: InputEvent) -> void:
	if not game_started:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			touch_points[event.index] = event.position
		else:
			touch_points.erase(event.index)
		_update_touch_controls()
	elif event is InputEventScreenDrag:
		touch_points[event.index] = event.position
		_update_touch_controls()

func _update_touch_controls() -> void:
	var size := get_viewport().get_visible_rect().size
	steer_axis = 0.0
	touch_accel = false
	touch_reverse = false
	for point in touch_points.values():
		var p: Vector2 = point
		if p.y >= size.y * 0.62:
			if p.x < size.x * 0.22:
				steer_axis = -1.0
			elif p.x < size.x * 0.43:
				steer_axis = 1.0
			elif p.x >= size.x * 0.82:
				touch_accel = true
			elif p.x >= size.x * 0.64:
				touch_reverse = true

func _build_intro() -> void:
	screen_layer = CanvasLayer.new()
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
	intro.text = "A super-realistic derby game. Beautiful scenery, lots of cars, races and derbies. A free-drive mode where you can explore beautiful cities and landscapes while still being able to collide. Satisfying vehicle damage and soft-body-inspired physics.\n\nEvery car is free to choose. Win races and derbies to earn money, then spend it upgrading your cars.\n\nDrive against intelligent AI when you want company, or race and play with friends in online multiplayer. Chat with other players in-game and play together across Windows, Android and Linux. Multiplayer requires an internet connection. macOS is not supported."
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
	var background := ColorRect.new()
	background.color = Color(0.015, 0.018, 0.022)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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
	_add_menu_button(menu, "GARAGE  ·  COMING SOON", func(): _show_notice("The free-car garage and upgrade system are planned for a future update."))

	var footer := Label.new()
	footer.text = "ANDROID BUILD  •  EARLY PROTOTYPE"
	footer.position = Vector2(75, 650)
	footer.add_theme_font_size_override("font_size", 14)
	footer.add_theme_color_override("font_color", Color(0.42, 0.45, 0.49))
	root.add_child(footer)

func _add_menu_button(parent: VBoxContainer, caption: String, action: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(390, 58)
	button.add_theme_font_size_override("font_size", 19)
	button.pressed.connect(action)
	parent.add_child(button)

func _show_notice(message: String) -> void:
	var dialog := AcceptDialog.new()
	dialog.dialog_text = message
	dialog.title = "COMING SOON"
	add_child(dialog)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered()

func _start_game(mode: String) -> void:
	current_mode = mode
	game_started = true
	for child in screen_layer.get_children():
		child.queue_free()
	_build_world()
	_build_player()
	if current_mode == "DERBY" or current_mode == "RACE":
		if current_mode == "RACE":
			_build_race_route()
		_build_opponents()
	_build_camera()
	_build_ui()

func _physics_process(delta: float) -> void:
	if not game_started:
		return
	elapsed += delta
	if is_instance_valid(player):
		_drive_player(delta)
		_update_camera(delta)
		_update_hud()
	for rival in opponents:
		if is_instance_valid(rival):
			_drive_ai(rival, delta)
	if current_mode == "RACE" and not race_finished:
		_update_race_progress()

func _build_scenery() -> void:
	# Large terrain backdrop gives the arena a horizon instead of an empty void.
	var terrain := MeshInstance3D.new()
	var terrain_mesh := PlaneMesh.new()
	terrain_mesh.size = Vector2(520, 520)
	terrain.mesh = terrain_mesh
	terrain.position.y = -0.48
	var terrain_mat := StandardMaterial3D.new()
	terrain_mat.albedo_color = Color(0.16, 0.22, 0.16)
	terrain_mat.roughness = 1.0
	terrain.material_override = terrain_mat
	add_child(terrain)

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
			add_child(lamp)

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
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)

	_build_scenery()

	var floor_body := StaticBody3D.new()
	floor_body.name = "DirtArena"
	add_child(floor_body)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(ARENA_SIZE, ARENA_SIZE)
	floor_mesh.mesh = plane
	var dirt := StandardMaterial3D.new()
	dirt.albedo_color = Color(0.30, 0.24, 0.17)
	dirt.roughness = 1.0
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

func _make_car(car_name: String, paint: Color, at: Vector3, is_player: bool) -> RigidBody3D:
	var car := RigidBody3D.new()
	car.name = car_name
	car.mass = 1250.0
	car.gravity_scale = 1.0
	car.linear_damp = 0.18
	car.angular_damp = 2.4
	car.continuous_cd = true
	car.position = at
	car.contact_monitor = true
	car.max_contacts_reported = 8
	car.collision_layer = 1
	car.collision_mask = 1
	add_child(car)

	var body_mesh := MeshInstance3D.new()
	var body := BoxMesh.new()
	body.size = Vector3(2.05, 0.48, 3.65)
	body_mesh.mesh = body
	var mat := StandardMaterial3D.new()
	mat.albedo_color = paint
	mat.metallic = 0.25
	mat.roughness = 0.48
	body_mesh.material_override = mat
	body_mesh.position.y = 0.72
	car.add_child(body_mesh)
	car.set_meta("body_mesh", body_mesh)
	car.set_meta("durability", 100.0)
	car.set_meta("last_hit_time", -10.0)
	car.set_meta("wrecked", false)
	_add_car_panel(car, Vector3(0, 0.78, -1.25), Vector3(1.92, 0.24, 1.15), paint, 0.22)
	_add_car_panel(car, Vector3(0, 0.78, 1.28), Vector3(1.92, 0.24, 1.0), paint, 0.22)
	_add_car_panel(car, Vector3(0, 1.18, -0.15), Vector3(1.58, 0.62, 1.72), Color(0.055, 0.085, 0.105), 0.12)
	_add_car_panel(car, Vector3(0, 1.49, -0.15), Vector3(1.48, 0.08, 1.55), paint, 0.18)
	_add_car_panel(car, Vector3(0, 0.48, -2.12), Vector3(2.12, 0.18, 0.24), Color(0.24, 0.26, 0.28), 0.45)
	_add_car_panel(car, Vector3(0, 0.48, 2.12), Vector3(2.12, 0.18, 0.24), Color(0.24, 0.26, 0.28), 0.45)
	for side in [-1.0, 1.0]:
		_add_car_panel(car, Vector3(side * 1.035, 0.92, -0.55), Vector3(0.10, 0.42, 1.12), paint, 0.3)
		_add_car_panel(car, Vector3(side * 1.035, 0.92, 0.75), Vector3(0.10, 0.42, 0.92), paint, 0.3)
		_add_car_panel(car, Vector3(side * 0.72, 0.79, -1.88), Vector3(0.34, 0.16, 0.07), Color(0.88, 0.92, 1.0), 0.1, true)
		_add_car_panel(car, Vector3(side * 0.72, 0.79, 1.88), Vector3(0.34, 0.16, 0.07), Color(0.8, 0.035, 0.02), 0.1, true)

	var cabin_mesh := MeshInstance3D.new()
	var cabin := BoxMesh.new()
	cabin.size = Vector3(1.72, 0.72, 1.8)
	cabin_mesh.mesh = cabin
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.075, 0.12, 0.15)
	glass.metallic = 0.45
	glass.roughness = 0.18
	cabin_mesh.material_override = glass
	cabin_mesh.position = Vector3(0, 1.32, -0.15)
	car.add_child(cabin_mesh)

	for x in [-1.12, 1.12]:
		for z in [-1.28, 1.28]:
			var wheel := MeshInstance3D.new()
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.43
			cylinder.bottom_radius = 0.43
			cylinder.height = 0.28
			wheel.mesh = cylinder
			wheel.rotation_degrees.z = 90
			wheel.position = Vector3(x, 0.43, z)
			var rubber := StandardMaterial3D.new()
			rubber.albedo_color = Color(0.035, 0.035, 0.04)
			wheel.material_override = rubber
			car.add_child(wheel)
			var hub := MeshInstance3D.new()
			var hub_mesh := CylinderMesh.new()
			hub_mesh.top_radius = 0.19
			hub_mesh.bottom_radius = 0.19
			hub_mesh.height = 0.30
			hub.mesh = hub_mesh
			hub.rotation_degrees.z = 90
			hub.position = Vector3(x, 0.43, z)
			var hub_mat := StandardMaterial3D.new()
			hub_mat.albedo_color = Color(0.48, 0.51, 0.55)
			hub_mat.metallic = 0.82
			hub_mat.roughness = 0.25
			hub.material_override = hub_mat
			car.add_child(hub)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.15, 1.0, 4.0)
	collision.shape = shape
	collision.position.y = 0.68
	car.add_child(collision)

	var bumper := MeshInstance3D.new()
	var bumper_mesh := BoxMesh.new()
	bumper_mesh.size = Vector3(2.25, 0.2, 0.25)
	bumper.mesh = bumper_mesh
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.18, 0.19, 0.2)
	bumper.material_override = steel
	bumper.position = Vector3(0, 0.42, -2.05)
	car.add_child(bumper)
	car.body_entered.connect(_on_car_collision.bind(car))
	return car

func _build_player() -> void:
	player = _make_car("Player", Color(0.86, 0.12, 0.055), Vector3(0, 1.5, 20), true)
	player.freeze = false

func _build_opponents() -> void:
	var paints := [Color(0.08, 0.35, 0.82), Color(0.9, 0.66, 0.06), Color(0.12, 0.58, 0.25), Color(0.55, 0.16, 0.68), Color(0.82, 0.82, 0.78)]
	var starts := [Vector3(-18, 1.5, -12), Vector3(18, 1.5, -14), Vector3(-22, 1.5, 8), Vector3(22, 1.5, 10), Vector3(0, 1.5, -25)]
	for i in starts.size():
		var rival := _make_car("Rival_%d" % i, paints[i], starts[i], false)
		rival.rotation.y = randf_range(-PI, PI)
		opponents.append(rival)

func _drive_player(delta: float) -> void:
	var forward := -player.global_transform.basis.z
	var speed := player.linear_velocity.dot(forward)
	var throttle := 0.0
	if touch_accel or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): throttle += 1.0
	if touch_reverse or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): throttle -= 1.0
	player.apply_central_force(forward * throttle * ACCELERATION * player.mass)
	var steer := steer_axis
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): steer -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): steer += 1.0
	if abs(speed) > 0.8:
		player.apply_torque(Vector3.UP * steer * STEER_RATE * player.mass * clamp(abs(speed) / 10.0, 0.25, 1.0) * sign(speed))
	if speed > MAX_SPEED:
		player.linear_velocity -= forward * (speed - MAX_SPEED)
	if speed < -12.0:
		player.linear_velocity -= forward * (speed + 12.0)
	if player.global_position.y < -8:
		player.global_position = Vector3(0, 2, 18)
		player.linear_velocity = Vector3.ZERO

func _drive_ai(car: RigidBody3D, delta: float) -> void:
	if car.get_meta("wrecked", false):
		return
	var target := player.global_position
	if current_mode == "RACE" and race_points.size() > 0:
		var index: int = int(race_ai_checkpoint.get(car.get_instance_id(), 0))
		target = race_points[index]
		if car.global_position.distance_to(target) < 9.0:
			index = (index + 1) % race_points.size()
			race_ai_checkpoint[car.get_instance_id()] = index
	var offset := target - car.global_position
	offset.y = 0.0
	if current_mode == "DERBY":
		if absf(car.global_position.x) > 27.0 or absf(car.global_position.z) > 27.0:
			offset = -car.global_position
			offset.y = 0.0
		elif offset.length() < 7.0:
			offset += Vector3(randf_range(-2.0, 2.0), 0.0, randf_range(-2.0, 2.0))
	var local_target := car.global_transform.basis.inverse() * offset.normalized()
	var angle := atan2(local_target.x, -local_target.z)
	var steer := clampf(angle * 1.8, -1.0, 1.0)
	var speed := car.linear_velocity.length()
	var forward := -car.global_transform.basis.z
	var stuck_time: float = float(car.get_meta("stuck_time", 0.0))
	if speed < 1.0 and offset.length() > 8.0:
		stuck_time += delta
	else:
		stuck_time = 0.0
	car.set_meta("stuck_time", stuck_time)
	if stuck_time > 2.2:
		car.apply_central_force(-forward * car.mass * 13.0)
		car.apply_torque(Vector3.UP * -steer * car.mass * 1.5)
	else:
		car.apply_torque(Vector3.UP * -steer * car.mass * 2.4)
		var throttle := 1.0 if absf(angle) < 1.1 else 0.58
		car.apply_central_force(forward * car.mass * 17.0 * throttle)
	if speed > 22.0:
		car.linear_velocity = car.linear_velocity.normalized() * 22.0
	if car.global_position.y < -8:
		car.global_position = Vector3(randf_range(-18, 18), 2, randf_range(-18, 18))
		car.linear_velocity = Vector3.ZERO

func _build_camera() -> void:
	camera_rig = Node3D.new()
	add_child(camera_rig)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 7, 12)
	camera.rotation_degrees = Vector3(-18, 0, 0)
	camera.current = true
	camera.fov = 72
	camera_rig.add_child(camera)

func _update_camera(delta: float) -> void:
	var desired := player.global_position + Vector3(0, 7, 11)
	camera_rig.global_position = camera_rig.global_position.lerp(desired, 1.0 - exp(-4.0 * delta))
	camera_rig.look_at(player.global_position + Vector3(0, 0.8, 0), Vector3.UP)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := ColorRect.new()
	panel.color = Color(0.025, 0.03, 0.035, 0.72)
	panel.position = Vector2(18, 18)
	panel.size = Vector2(270, 112)
	layer.add_child(panel)

	hud = Label.new()
	hud.position = Vector2(32, 24)
	hud.add_theme_font_size_override("font_size", 22)
	hud.text = current_mode
	layer.add_child(hud)
	speed_label = Label.new()
	speed_label.position = Vector2(32, 55)
	speed_label.add_theme_font_size_override("font_size", 20)
	layer.add_child(speed_label)
	health_label = Label.new()
	health_label.position = Vector2(32, 83)
	health_label.add_theme_font_size_override("font_size", 17)
	layer.add_child(health_label)
	count_label = Label.new()
	count_label.position = Vector2(32, 110)
	count_label.add_theme_font_size_override("font_size", 17)
	layer.add_child(count_label)

	_add_touch_hint(layer, "◀", Vector2(28, 565), Vector2(125, 110))
	_add_touch_hint(layer, "▶", Vector2(165, 565), Vector2(125, 110))
	_add_pedal(layer, "REVERSE", "▼", Vector2(880, 555), Vector2(150, 135))
	_add_pedal(layer, "ACCELERATE", "▲", Vector2(1055, 535), Vector2(170, 155))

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
	health_label.text = "DURABILITY   %d%%" % int(health)
	if current_mode == "RACE":
		count_label.text = "LAP   %d / %d   CHECKPOINT %d/%d" % [race_lap, race_total_laps, race_checkpoint + 1, race_points.size()]
	else:
		var active := 0
		for rival in opponents:
			if is_instance_valid(rival) and not rival.get_meta("wrecked", false):
				active += 1
		count_label.text = "OPPONENTS   %d" % active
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
	if player.global_position.distance_to(race_points[race_checkpoint]) < 8.0:
		race_checkpoint += 1
		if race_checkpoint >= race_points.size():
			race_checkpoint = 0
			race_lap += 1
			if race_lap > race_total_laps:
				race_finished = true
				var dialog := AcceptDialog.new()
				dialog.title = "RACE COMPLETE"
				dialog.dialog_text = "You finished the 3-lap race."
				add_child(dialog)
				dialog.popup_centered()

func _on_car_collision(other: Node, car: RigidBody3D) -> void:
	if car.get_meta("wrecked", false):
		return
	if other is RigidBody3D and other != car:
		var relative_speed: float = (car.linear_velocity - other.linear_velocity).length()
		if relative_speed > 2.5:
			var now := elapsed
			if now - float(car.get_meta("last_hit_time", -10.0)) > 0.18:
				car.set_meta("last_hit_time", now)
				_apply_car_damage(car, (relative_speed - 2.5) * 1.25, other.global_position)
			if not other.get_meta("wrecked", false) and now - float(other.get_meta("last_hit_time", -10.0)) > 0.18:
				other.set_meta("last_hit_time", now)
				_apply_car_damage(other, (relative_speed - 2.5) * 1.25, car.global_position)

func _apply_car_damage(car: RigidBody3D, amount: float, impact_from: Vector3) -> void:
	var durability := maxf(0.0, float(car.get_meta("durability", 100.0)) - amount)
	car.set_meta("durability", durability)
	var body_mesh := car.get_meta("body_mesh") as MeshInstance3D
	if is_instance_valid(body_mesh):
		var local_hit := car.to_local(impact_from)
		var dent := clampf(amount / 90.0, 0.015, 0.16)
		body_mesh.scale.x = maxf(0.72, body_mesh.scale.x - dent * 0.12)
		body_mesh.scale.y = maxf(0.62, body_mesh.scale.y - dent * 0.35)
		body_mesh.scale.z = maxf(0.78, body_mesh.scale.z - dent * 0.10)
		body_mesh.position.y = maxf(0.48, body_mesh.position.y - dent * 0.18)
		for child in car.get_children():
			if child is MeshInstance3D and child != body_mesh:
				if absf(local_hit.x) > 0.55 and absf(child.position.x) > 0.8 and signf(local_hit.x) == signf(child.position.x):
					child.position.x = move_toward(child.position.x, 0.0, dent * 0.5)
	if durability <= 0.0:
		_destroy_car(car)

func _destroy_car(car: RigidBody3D) -> void:
	if car.get_meta("wrecked", false):
		return
	car.set_meta("wrecked", true)
	car.set_meta("durability", 0.0)
	car.freeze = true
	var wreck_mat := StandardMaterial3D.new()
	wreck_mat.albedo_color = Color(0.10, 0.095, 0.09)
	wreck_mat.roughness = 0.95
	for child in car.get_children():
		if child is MeshInstance3D:
			child.material_override = wreck_mat
	var burst := GPUParticles3D.new()
	burst.amount = 36
	burst.one_shot = true
	burst.lifetime = 1.2
	burst.explosiveness = 1.0
	var particle_mesh := SphereMesh.new()
	particle_mesh.radius = 0.12
	particle_mesh.height = 0.24
	burst.draw_pass_1 = particle_mesh
	var process := ParticleProcessMaterial.new()
	process.direction = Vector3.UP
	process.spread = 180.0
	process.initial_velocity_min = 2.0
	process.initial_velocity_max = 8.0
	process.gravity = Vector3(0, -4.0, 0)
	burst.process_material = process
	car.add_child(burst)
	burst.position.y = 0.8
	burst.emitting = true
	var flash := OmniLight3D.new()
	flash.light_color = Color(1.0, 0.24, 0.035)
	flash.light_energy = 5.0
	flash.omni_range = 9.0
	car.add_child(flash)
	var tween := create_tween()
	tween.tween_property(flash, "light_energy", 0.0, 0.65)
	tween.tween_callback(flash.queue_free)
	if car in opponents:
		opponents.erase(car)
