extends Node3D

const ARENA_SIZE := 74.0
const MAX_SPEED := 34.0
const ACCELERATION := 25.0
const STEER_RATE := 2.2

var player: RigidBody3D
var opponents: Array[RigidBody3D] = []
var touch_points: Dictionary = {}
var touch_accel := false
var touch_brake := false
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
	touch_brake = false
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
				touch_brake = true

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
	_add_menu_button(menu, "RACES  ·  COMING SOON", func(): _show_notice("Races are planned for a future update."))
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
	if current_mode == "DERBY":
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

func _build_world() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.65, 0.68, 0.72)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)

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
	body.size = Vector3(2.1, 0.72, 4.0)
	body_mesh.mesh = body
	var mat := StandardMaterial3D.new()
	mat.albedo_color = paint
	mat.metallic = 0.25
	mat.roughness = 0.48
	body_mesh.material_override = mat
	body_mesh.position.y = 0.65
	car.add_child(body_mesh)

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
	if touch_brake or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): throttle -= 0.75
	player.apply_central_force(forward * throttle * ACCELERATION * player.mass)
	var steer := steer_axis
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): steer -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): steer += 1.0
	if abs(speed) > 0.8:
		player.apply_torque(Vector3.UP * -steer * STEER_RATE * player.mass * clamp(abs(speed) / 10.0, 0.25, 1.0) * sign(speed))
	if speed > MAX_SPEED:
		player.linear_velocity -= forward * (speed - MAX_SPEED)
	if player.global_position.y < -8:
		player.global_position = Vector3(0, 2, 18)
		player.linear_velocity = Vector3.ZERO

func _drive_ai(car: RigidBody3D, delta: float) -> void:
	var offset := player.global_position - car.global_position
	offset.y = 0
	var desired := offset.normalized()
	var forward := -car.global_transform.basis.z
	var turn := forward.cross(desired).y
	car.apply_torque(Vector3.UP * clamp(turn, -1.0, 1.0) * 9500.0)
	car.apply_central_force(forward * 15000.0)
	if car.linear_velocity.length() > 25.0:
		car.linear_velocity = car.linear_velocity.normalized() * 25.0
	if car.global_position.y < -8:
		car.global_position = Vector3(randf_range(-20, 20), 2, randf_range(-20, 20))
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
	_add_touch_hint(layer, "BRAKE", Vector2(900, 590), Vector2(140, 90))
	_add_touch_hint(layer, "GAS", Vector2(1070, 550), Vector2(165, 130))

func _add_touch_hint(parent: CanvasLayer, caption: String, pos: Vector2, dimensions: Vector2) -> void:
	var panel := Panel.new()
	panel.position = pos
	panel.size = dimensions
	panel.modulate = Color(1, 1, 1, 0.45)
	parent.add_child(panel)
	var label := Label.new()
	label.text = caption
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 22)
	panel.add_child(label)

func _update_hud() -> void:
	var speed := int(player.linear_velocity.length() * 3.6)
	speed_label.text = "SPEED   %d km/h" % speed
	health_label.text = "DAMAGE   %d%%" % int(100.0 - health)
	count_label.text = "RIVALS   %d" % opponents.size()
	hud.text = current_mode

func _on_car_collision(other: Node, car: RigidBody3D) -> void:
	if car == player and other in opponents:
		var impact := player.linear_velocity.length()
		if impact > 3.0:
			health = maxf(0.0, health - impact * 0.22)
			hits += 1
