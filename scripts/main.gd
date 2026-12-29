extends Node3D

const ARENA_SIZE := 74.0
const VEHICLE_VISUAL_SCALE := 1.0
const CITY_ENVIRONMENT_SCALE := 1.0
const CAMERA_VIEW_NAMES := ["CHASE", "HOOD", "COCKPIT"]
const BACKGROUND_MUSIC_TRACKS: Array[AudioStream] = [preload("res://assets/music/the_weight_of_granite.mp3")]
const MAX_SPEED := 34.0
const ACCELERATION := 25.0
const STEER_RATE := 2.85
const STEER_ACCEL := 11.5
const AI_STEER_RATE := 2.05
const AI_STEER_ACCEL := 8.5
const CAR_CATALOG = [
	{"name":"BMW M4 (CUSTOM)","price":45000,"tier":"SPECIAL / CUSTOM","class":"CUSTOM BMW COUPE","paint":Color(0.12,0.16,0.22),"width":1.98,"length":4.78,"cabin_width":1.50,"cabin_length":1.62,"cabin_height":0.52,"max_speed":42.0,"acceleration":29.0,"handling":2.85,"mass":1580.0},
	{"name":"BMW M4 GT3","price":85000,"tier":"GT3 / TRACK","class":"BMW M4 GT3 RACE CAR","paint":Color(0.82,0.84,0.88),"width":2.04,"length":4.92,"cabin_width":1.52,"cabin_length":1.72,"cabin_height":0.50,"max_speed":49.0,"acceleration":33.0,"handling":3.35,"mass":1250.0},
	{"name":"2009 SSC ULTIMATE AERO TT","price":120000,"tier":"HYPERCAR / 2009","class":"SSC ULTIMATE AERO HYPERCAR","paint":Color(0.66,0.69,0.73),"width":1.99,"length":4.47,"cabin_width":1.50,"cabin_length":1.68,"cabin_height":0.48,"max_speed":56.0,"acceleration":36.0,"handling":3.25,"mass":1247.0}
]

var player: RigidBody3D
var crash_engine_bridge: DriveMasterCrashEngineBridge
var opponents: Array[RigidBody3D] = []
var touch_points: Dictionary = {}
var touch_accel := false
var touch_reverse := false
var steer_axis := 0.0
var hits := 0
var elapsed := 0.0
var hud: Label
var speed_label: Label
var headlight_button: Button
var count_label: Label
var camera_rig: Node3D
var game_camera: Camera3D
var cockpit_view := false
var camera_view_mode := 0
var camera_mode_buttons: Array[Button] = []
var cockpit_camera_height := 0.43
var cockpit_height_slider: HSlider
var cockpit_height_label: Label
var cockpit_height_panel: PanelContainer
var free_drive_spawn_position := Vector3(0, 1.5, 20)
var free_drive_spawn_yaw := 0.0
var camera_orbit_yaw := 0.0
var camera_orbit_pitch := 24.0
var view_button: Button
var music_player: AudioStreamPlayer
var crash_player: AudioStreamPlayer3D
var engine_stream: AudioStreamWAV
var music_tracks: Array[AudioStream] = []
var music_track_order: Array[int] = []
var music_track_cursor := 0
var crash_stream: AudioStreamWAV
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
var garage_preview_container: SubViewportContainer
var city_tiles: Array[Node3D] = []
var city_tile_centers: Array[Vector3] = []
var city_collision_shapes: Array[CollisionShape3D] = []
var active_city_collision_index := -1
var city_tile_visibility_radius := INF
var city_mesh_visibility_distance := 0.0
var game_result_shown := false
var derby_round_active := false
var developer_ai_enabled := true
var game_ui_layer: CanvasLayer
var wallet := 0
var owned_cars: Array = [0]
var car_upgrades: Dictionary = {}
var car_paints: Dictionary = {}
var car_rims: Dictionary = {}
var car_kits: Dictionary = {}
var garage_car_index := 0
var opponent_corner_label: Label
var derby_total_opponents := 0
var reward_paid_this_event := false
var _dynamic_lights: Array[OmniLight3D] = []
var _mobile_light_update_timer := 0.0
var headlights_enabled := false
var developer_mode_enabled := false
var developer_lab_root: Control
var vr_preview_root: Control
var vr_preview_active := false
var vr_preview_profile := "QUEST 3S"
var vr_preview_profile_label: Label
var vr_preview_cameras: Array[Camera3D] = []
var vr_preview_stats_label: Label
var vr_preview_stats_timer := 0.0
var vr_preview_yaw := 0.0
var vr_preview_pitch := 0.0
var vr_preview_settings := {
	"head_look": true,
	"floating_hud": true,
	"comfort_vignette": false,
	"controller_markers": true,
	"controller_pointer": false,
	"debug_stats": true
}

const PAINT_NAMES := ["ARCTIC", "RACING RED", "ELECTRIC BLUE", "LIME", "SUNSET ORANGE", "VIOLET", "GRAPHITE", "GOLD", "PEARL"]
const PAINT_COLORS := [Color(0.88,0.91,0.94), Color(0.78,0.055,0.035), Color(0.035,0.27,0.88), Color(0.22,0.78,0.16), Color(0.96,0.27,0.035), Color(0.40,0.12,0.72), Color(0.10,0.12,0.15), Color(0.82,0.60,0.08), Color(0.60,0.74,0.76)]
const RIM_NAMES := ["SILVER", "BLACK", "GOLD", "BRONZE", "WHITE", "GUNMETAL"]
const RIM_COLORS := [Color(0.72,0.77,0.82), Color(0.035,0.04,0.05), Color(0.82,0.58,0.12), Color(0.42,0.22,0.11), Color(0.92,0.93,0.94), Color(0.22,0.27,0.32)]
const BODY_KIT_NAMES := ["STOCK", "TRACK", "ARMORED"]

func _ready() -> void:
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
		get_viewport().scaling_3d_scale = 0.8
	_load_progress()
	_build_intro()
	_setup_audio()
	crash_engine_bridge = DriveMasterCrashEngineBridge.new()
	crash_engine_bridge.initialize()

func _process(delta: float) -> void:
	if not game_started and is_instance_valid(preview_car):
		preview_car.rotation.y += delta * (0.16 if OS.has_feature("mobile") else 0.28)
	if vr_preview_active and bool(vr_preview_settings.get("debug_stats", true)) and is_instance_valid(vr_preview_stats_label):
		vr_preview_stats_timer -= delta
		if vr_preview_stats_timer <= 0.0:
			vr_preview_stats_timer = 0.35
			vr_preview_stats_label.text = "LOCAL PREVIEW  ·  %d FPS" % Engine.get_frames_per_second()
	if game_started:
		_animate_car_visuals(delta)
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
	# Drag directly on the garage preview to inspect the vehicle.
	if not game_started and is_instance_valid(preview_car) and is_instance_valid(garage_preview_container):
		var preview_rect := garage_preview_container.get_global_rect()
		if event is InputEventScreenDrag and preview_rect.has_point(event.position):
			preview_car.rotation.y -= event.relative.x * 0.010
			return
		if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and preview_rect.has_point(event.position):
			preview_car.rotation.y -= event.relative.x * 0.010
			return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_L and game_started:
		_toggle_player_headlights()
	if vr_preview_active:
		if event is InputEventScreenDrag and bool(vr_preview_settings.get("head_look", true)):
			vr_preview_yaw = clampf(vr_preview_yaw - event.relative.x * 0.12, -65.0, 65.0)
			vr_preview_pitch = clampf(vr_preview_pitch - event.relative.y * 0.10, -28.0, 28.0)
			_apply_vr_preview_camera_rotation()
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			touch_points[event.index] = event.position
		else:
			touch_points.erase(event.index)
		_update_touch_controls()
	elif event is InputEventScreenDrag:
		var dragging_camera_ui := false
		if is_instance_valid(cockpit_height_panel):
			dragging_camera_ui = cockpit_height_panel.get_global_rect().has_point(event.position)
		if is_instance_valid(view_button) and view_button.get_global_rect().has_point(event.position):
			dragging_camera_ui = true
		if game_started and not dragging_camera_ui and event.position.y < get_viewport().get_visible_rect().size.y * 0.68:
			camera_orbit_yaw = wrapf(camera_orbit_yaw - event.relative.x * 0.22, -180.0, 180.0)
			camera_orbit_pitch = clampf(camera_orbit_pitch - event.relative.y * 0.16, 8.0, 58.0)
		touch_points[event.index] = event.position
		_update_touch_controls()

func _update_touch_controls() -> void:
	var size := get_viewport().get_visible_rect().size
	var left_pressed := false
	var right_pressed := false
	for point in touch_points.values():
		var p: Vector2 = point
		if p.y >= size.y * 0.62:
			var x_ratio := p.x / maxf(size.x, 1.0)
			# Steering pads remain coordinate-based. Pedals use their own
			# Button down/up signals so reverse and accelerate cannot swap.
			if x_ratio < 0.125:
				left_pressed = true
			elif x_ratio < 0.24:
				right_pressed = true
	steer_axis = float(right_pressed) - float(left_pressed)


func _set_touch_reverse(pressed: bool) -> void:
	touch_reverse = pressed


func _set_touch_accelerate(pressed: bool) -> void:
	touch_accel = pressed


func _setup_audio() -> void:
	if not is_instance_valid(music_player):
		music_player = AudioStreamPlayer.new()
		music_player.name = "BackgroundMusic"
		music_player.volume_db = -8.0
		music_player.bus = "Master"
		music_player.process_mode = Node.PROCESS_MODE_ALWAYS
		music_player.finished.connect(_play_next_music_track)
		add_child(music_player)
		_load_music_playlist()
		_play_next_music_track()
	if not is_instance_valid(crash_player):
		crash_stream = _make_crash_sound()
		crash_player = AudioStreamPlayer3D.new()
		crash_player.name = "CrashAudio"
		crash_player.stream = crash_stream
		crash_player.volume_db = -5.0
		crash_player.max_distance = 90.0
		add_child(crash_player)
	engine_stream = _make_engine_loop()

func _load_music_playlist() -> void:
	music_tracks.clear()
	music_track_order.clear()
	music_track_cursor = 0
	# Preloaded resources are included in the exported Android PCK at build time.
	for track in BACKGROUND_MUSIC_TRACKS:
		if track != null:
			music_tracks.append(track)
	if music_tracks.is_empty():
		push_warning("No background music tracks were preloaded.")
		return
	music_track_order.resize(music_tracks.size())
	for i in range(music_tracks.size()):
		music_track_order[i] = i
	music_track_order.shuffle()

func _play_next_music_track() -> void:
	if not is_instance_valid(music_player) or music_tracks.is_empty():
		return
	if music_track_cursor >= music_track_order.size():
		music_track_order.shuffle()
		music_track_cursor = 0
		if music_track_order.size() > 1 and music_track_order[0] == music_player.get_meta("last_track_index", -1):
			music_track_order.reverse()
	var track_index: int = music_track_order[music_track_cursor]
	music_track_cursor += 1
	music_player.set_meta("last_track_index", track_index)
	music_player.stream = music_tracks[track_index]
	music_player.play()

func _make_wav(samples: PackedByteArray, frames: int, looped: bool) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	stream.stereo = false
	stream.data = samples
	if looped:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = frames
	return stream

func _make_piano_loop() -> AudioStreamWAV:
	var rate := 22050
	var frames := rate * 6
	var samples := PackedByteArray()
	samples.resize(frames * 2)
	var notes := [261.63, 329.63, 392.00, 523.25, 392.00, 329.63, 293.66, 349.23]
	for i in range(frames):
		var time := float(i) / float(rate)
		var note_index := int(time / 0.75) % notes.size()
		var local_time := fmod(time, 0.75)
		var frequency: float = notes[note_index]
		var envelope := exp(-local_time * 2.4)
		var fundamental := sin(TAU * frequency * local_time)
		var second := sin(TAU * frequency * 2.0 * local_time) * 0.32
		var third := sin(TAU * frequency * 3.0 * local_time) * 0.12
		var lower := sin(TAU * (frequency * 0.5) * time) * 0.10
		var value := (fundamental + second + third) * envelope * 0.19 + lower * 0.12
		samples.encode_s16(i * 2, int(clampf(value, -0.98, 0.98) * 32767.0))
	return _make_wav(samples, frames, true)

func _make_engine_loop() -> AudioStreamWAV:
	var rate := 22050
	var frames := rate
	var samples := PackedByteArray()
	samples.resize(frames * 2)
	for i in range(frames):
		var time := float(i) / float(rate)
		var value := sin(TAU * 58.0 * time) * 0.42 + sin(TAU * 116.0 * time) * 0.22 + sin(TAU * 174.0 * time) * 0.10
		value += sin(TAU * 29.0 * time) * 0.18
		samples.encode_s16(i * 2, int(clampf(value * 0.42, -0.9, 0.9) * 32767.0))
	return _make_wav(samples, frames, true)

func _make_crash_sound() -> AudioStreamWAV:
	var rate := 22050
	var frames := int(rate * 0.52)
	var samples := PackedByteArray()
	samples.resize(frames * 2)
	for i in range(frames):
		var time := float(i) / float(rate)
		var envelope := exp(-time * 8.0)
		var noise := sin(float(i) * 12.9898) * sin(float(i) * 78.233)
		var metal := sin(TAU * (92.0 + time * 120.0) * time) * 0.35
		var value := (noise * 0.72 + metal) * envelope * 0.62
		samples.encode_s16(i * 2, int(clampf(value, -0.98, 0.98) * 32767.0))
	return _make_wav(samples, frames, false)

func _play_crash_sound(car: RigidBody3D, impact_speed: float) -> void:
	if not is_instance_valid(crash_player) or impact_speed < 6.0:
		return
	crash_player.global_position = car.global_position
	crash_player.pitch_scale = randf_range(0.88, 1.12)
	crash_player.volume_db = clampf(-8.0 + impact_speed * 0.12, -8.0, 0.0)
	crash_player.play()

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
	logo.text = "DRIVEMASTER"
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.add_theme_font_size_override("font_size", 42)
	logo.add_theme_color_override("font_color", Color(0.94, 0.94, 0.94))
	center.add_child(logo)

	var intro := Label.new()
	intro.text = "A super-realistic derby game. Beautiful scenery, lots of cars, races and derbies. A free-drive mode where you can explore beautiful cities and landscapes while still being able to collide. Real-time vehicle collisions.\n\nCars must be unlocked with event winnings. Win races and derbies to earn money, then spend it upgrading your cars.\n\nDrive against intelligent AI when you want company, or race and play with friends in online multiplayer. Chat with other players in-game and play together across Windows, Android and Linux. Multiplayer requires an internet connection. macOS is not supported."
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
	_apply_ui_theme(root)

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
	title.text = "DRIVEMASTER"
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

	var developer_toggle := Button.new()
	developer_toggle.text = "DEVELOPER MODE  ·  %s" % ("ON" if developer_mode_enabled else "OFF")
	developer_toggle.position = Vector2(920, 570)
	developer_toggle.size = Vector2(290, 50)
	developer_toggle.add_theme_font_size_override("font_size", 17)
	developer_toggle.pressed.connect(_toggle_developer_mode)
	root.add_child(developer_toggle)
	if developer_mode_enabled:
		var developer_lab_button := Button.new()
		developer_lab_button.text = "OPEN DEVELOPER LAB"
		developer_lab_button.position = Vector2(920, 630)
		developer_lab_button.size = Vector2(290, 48)
		developer_lab_button.add_theme_font_size_override("font_size", 17)
		developer_lab_button.pressed.connect(_build_developer_lab)
		root.add_child(developer_lab_button)

	var footer := Label.new()
	footer.text = "ANDROID BUILD  •  EARLY PROTOTYPE"
	footer.position = Vector2(75, 650)
	footer.add_theme_font_size_override("font_size", 14)
	footer.add_theme_color_override("font_color", Color(0.42, 0.45, 0.49))
	root.add_child(footer)
	var hero_panel := Panel.new()
	hero_panel.position = Vector2(540, 175)
	hero_panel.size = Vector2(650, 365)
	var hero_style := StyleBoxFlat.new()
	hero_style.bg_color = Color(0.035, 0.052, 0.060, 0.96)
	hero_style.border_color = Color(0.12, 0.28, 0.24, 1.0)
	hero_style.set_border_width_all(2)
	hero_style.set_corner_radius_all(18)
	hero_panel.add_theme_stylebox_override("panel", hero_style)
	root.add_child(hero_panel)
	var hero_title := Label.new()
	hero_title.text = "BUILT TO DRIVE.\nMADE TO BREAK."
	hero_title.position = Vector2(42, 48)
	hero_title.size = Vector2(560, 150)
	hero_title.add_theme_font_size_override("font_size", 42)
	hero_title.add_theme_color_override("font_color", Color(0.93, 0.97, 0.95))
	hero_panel.add_child(hero_title)
	var hero_copy := Label.new()
	hero_copy.text = "OPEN CITY  /  STREET RACING  /  DESTRUCTION"
	hero_copy.position = Vector2(44, 220)
	hero_copy.size = Vector2(550, 40)
	hero_copy.add_theme_font_size_override("font_size", 17)
	hero_copy.add_theme_color_override("font_color", Color(0.42, 0.82, 0.65))
	hero_panel.add_child(hero_copy)
	var hero_note := Label.new()
	hero_note.text = "Choose a mode to enter the world.\nYour garage and progress are saved locally."
	hero_note.position = Vector2(44, 280)
	hero_note.size = Vector2(540, 75)
	hero_note.add_theme_font_size_override("font_size", 18)
	hero_note.add_theme_color_override("font_color", Color(0.68, 0.74, 0.76))
	hero_panel.add_child(hero_note)
	_apply_ui_theme(root)

func _apply_ui_theme(root: Node) -> void:
	for node in root.find_children("*", "Button", true, false):
		var button := node as Button
		var normal := StyleBoxFlat.new()
		normal.bg_color = Color(0.055, 0.075, 0.082, 1.0)
		normal.border_color = Color(0.17, 0.27, 0.26, 1.0)
		normal.set_border_width_all(1)
		normal.set_corner_radius_all(10)
		normal.content_margin_left = 14.0
		normal.content_margin_right = 14.0
		var hover := normal.duplicate() as StyleBoxFlat
		hover.bg_color = Color(0.10, 0.16, 0.15, 1.0)
		hover.border_color = Color(0.28, 0.82, 0.57, 1.0)
		var pressed := normal.duplicate() as StyleBoxFlat
		pressed.bg_color = Color(0.12, 0.24, 0.20, 1.0)
		button.add_theme_stylebox_override("normal", normal)
		button.add_theme_stylebox_override("hover", hover)
		button.add_theme_stylebox_override("pressed", pressed)
		button.add_theme_color_override("font_color", Color(0.91, 0.96, 0.94))
		button.add_theme_color_override("font_hover_color", Color(0.40, 0.94, 0.68))
		button.add_theme_font_size_override("font_size", 17)

func _add_menu_button(parent: VBoxContainer, caption: String, action: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(390, 58)
	button.add_theme_font_size_override("font_size", 19)
	button.pressed.connect(action)
	parent.add_child(button)


func _toggle_developer_mode() -> void:
	developer_mode_enabled = not developer_mode_enabled
	_save_progress()
	vr_preview_active = false
	vr_preview_cameras.clear()
	vr_preview_stats_label = null
	developer_lab_root = null
	vr_preview_root = null
	for child in screen_layer.get_children():
		child.queue_free()
	_build_main_menu()

func _build_developer_lab() -> void:
	if not developer_mode_enabled:
		return
	var root := Control.new()
	root.name = "DeveloperLab"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	screen_layer.add_child(root)
	developer_lab_root = root
	var background := ColorRect.new()
	background.color = Color(0.012, 0.016, 0.022, 0.985)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(background)
	var panel := Panel.new()
	panel.position = Vector2(40, 34)
	panel.size = Vector2(1200, 652)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.044, 0.055, 0.98)
	style.border_color = Color(0.18, 0.25, 0.32, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(18)
	panel.add_theme_stylebox_override("panel", style)
	root.add_child(panel)
	var title := Label.new()
	title.text = "DRIVEMASTER  /  DEVELOPER TOOLS"
	title.position = Vector2(32, 22)
	title.size = Vector2(760, 46)
	title.add_theme_font_size_override("font_size", 31)
	title.add_theme_color_override("font_color", Color(0.94, 0.96, 0.99))
	panel.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "TEST CONTROLS  ·  SANDBOX UTILITIES  ·  LIVE SESSION DEBUG"
	subtitle.position = Vector2(35, 67)
	subtitle.size = Vector2(820, 28)
	subtitle.add_theme_font_size_override("font_size", 15)
	subtitle.add_theme_color_override("font_color", Color(0.52, 0.64, 0.73))
	panel.add_child(subtitle)
	var disable_button := Button.new()
	disable_button.text = "DEVELOPER MODE: ON"
	disable_button.position = Vector2(820, 28)
	disable_button.size = Vector2(205, 46)
	disable_button.pressed.connect(_toggle_developer_mode)
	panel.add_child(disable_button)
	var back_button := Button.new()
	back_button.text = "BACK"
	back_button.position = Vector2(1040, 28)
	back_button.size = Vector2(125, 46)
	back_button.pressed.connect(_close_developer_lab)
	panel.add_child(back_button)
	var gameplay_heading := Label.new()
	gameplay_heading.text = "GAMEPLAY TESTING"
	gameplay_heading.position = Vector2(36, 124)
	gameplay_heading.size = Vector2(500, 32)
	gameplay_heading.add_theme_font_size_override("font_size", 21)
	gameplay_heading.add_theme_color_override("font_color", Color(0.88, 0.92, 0.96))
	panel.add_child(gameplay_heading)
	_dev_add_button(panel, "SPAWN TEST OPPONENT", Vector2(38, 174), _dev_spawn_opponent)
	_dev_add_button(panel, "ADD $10,000", Vector2(38, 366), _dev_add_cash)
	var ai_button := Button.new()
	ai_button.text = "AI DRIVING  ·  %s" % ("ON" if developer_ai_enabled else "OFF")
	ai_button.position = Vector2(38, 430)
	ai_button.size = Vector2(490, 52)
	ai_button.pressed.connect(func():
		developer_ai_enabled = not developer_ai_enabled
		ai_button.text = "AI DRIVING  ·  %s" % ("ON" if developer_ai_enabled else "OFF")
	)
	panel.add_child(ai_button)
	var debug_heading := Label.new()
	debug_heading.text = "LIVE DIAGNOSTICS"
	debug_heading.position = Vector2(590, 124)
	debug_heading.size = Vector2(500, 32)
	debug_heading.add_theme_font_size_override("font_size", 21)
	debug_heading.add_theme_color_override("font_color", Color(0.88, 0.92, 0.96))
	panel.add_child(debug_heading)
	var diagnostics := Label.new()
	diagnostics.position = Vector2(592, 174)
	diagnostics.size = Vector2(520, 250)
	diagnostics.add_theme_font_size_override("font_size", 18)
	diagnostics.add_theme_color_override("font_color", Color(0.68, 0.78, 0.84))
	diagnostics.text = "ENGINE  ·  GODOT %s\nRENDERER  ·  %s\nDISPLAY  ·  %s\nFPS  ·  %d\nCARS IN SESSION  ·  %d\nMODE  ·  %s" % [Engine.get_version_info().string, RenderingServer.get_video_adapter_name(), str(DisplayServer.window_get_size()), Engine.get_frames_per_second(), opponents.size() + (1 if is_instance_valid(player) else 0), current_mode]
	panel.add_child(diagnostics)
	var note := Label.new()
	note.text = "Tools are local testing utilities. Spawn and repair controls require an active gameplay session."
	note.position = Vector2(592, 448)
	note.size = Vector2(520, 72)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 15)
	note.add_theme_color_override("font_color", Color(0.56, 0.64, 0.72))
	panel.add_child(note)
	_apply_ui_theme(root)

func _dev_add_button(parent: Control, caption: String, at: Vector2, action: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.position = at
	button.size = Vector2(490, 52)
	button.add_theme_font_size_override("font_size", 17)
	button.pressed.connect(action)
	parent.add_child(button)

func _dev_spawn_opponent() -> void:
	if not is_instance_valid(player):
		return
	var index := (selected_car_index + opponents.size() + 1) % CAR_CATALOG.size()
	var profile: Dictionary = CAR_CATALOG[index]
	var spawn := player.global_position + player.global_transform.basis.x * 7.0 + player.global_transform.basis.z * 9.0
	spawn.y = 1.5
	var rival := _make_car("Dev_Rival_%d" % opponents.size(), profile["paint"], spawn, false, index)
	rival.set_meta("race_checkpoint", 0)
	rival.set_meta("race_lap", 1)
	rival.set_meta("race_finished", false)
	opponents.append(rival)
	derby_total_opponents = maxi(derby_total_opponents, opponents.size())
	if current_mode == "DERBY":
		derby_round_active = true
	_update_opponent_counter()

func _dev_add_cash() -> void:
	wallet += 10000
	_save_progress()
func _add_developer_toggle(parent: Control, caption: String, setting_key: String, at: Vector2) -> void:
	var toggle := CheckButton.new()
	toggle.text = caption
	toggle.position = at
	toggle.size = Vector2(510, 42)
	toggle.button_pressed = bool(vr_preview_settings.get(setting_key, false))
	toggle.add_theme_font_size_override("font_size", 17)
	toggle.toggled.connect(func(enabled: bool): _set_vr_preview_setting(setting_key, enabled))
	parent.add_child(toggle)

func _set_vr_preview_setting(setting_key: String, enabled: bool) -> void:
	vr_preview_settings[setting_key] = enabled
	_save_progress()

func _select_vr_preview_profile(profile: String) -> void:
	vr_preview_profile = profile
	_save_progress()
	if is_instance_valid(vr_preview_profile_label):
		vr_preview_profile_label.text = "SELECTED PRESET  ·  %s" % vr_preview_profile

func _close_developer_lab() -> void:
	if is_instance_valid(developer_lab_root):
		developer_lab_root.queue_free()
	developer_lab_root = null

func _open_vr_preview() -> void:
	_build_vr_preview(vr_preview_profile)

func _build_vr_preview(profile: String) -> void:
	if not developer_mode_enabled:
		return
	vr_preview_profile = profile
	vr_preview_active = true
	vr_preview_yaw = 0.0
	vr_preview_pitch = 0.0
	vr_preview_cameras.clear()
	vr_preview_stats_label = null
	vr_preview_stats_timer = 0.0
	if is_instance_valid(developer_lab_root):
		developer_lab_root.visible = false

	var root := Control.new()
	root.name = "VRVisualPreview"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	screen_layer.add_child(root)
	vr_preview_root = root

	var background := ColorRect.new()
	background.color = Color(0.008, 0.011, 0.016, 1.0)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(background)

	var heading := Label.new()
	heading.text = "VR DISPLAY PREVIEW  ·  %s" % profile
	heading.position = Vector2(42, 18)
	heading.size = Vector2(780, 40)
	heading.add_theme_font_size_override("font_size", 27)
	heading.add_theme_color_override("font_color", Color(0.93, 0.96, 0.99))
	root.add_child(heading)

	var hint := Label.new()
	hint.text = "SIMULATED STEREO VIEW  ·  %s" % ("DRAG TO LOOK AROUND" if bool(vr_preview_settings.get("head_look", true)) else "HEAD-LOOK SIMULATION OFF")
	hint.position = Vector2(45, 59)
	hint.size = Vector2(820, 26)
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color(0.54, 0.65, 0.74))
	root.add_child(hint)

	var back_button := Button.new()
	back_button.text = "BACK TO LAB"
	back_button.position = Vector2(1060, 18)
	back_button.size = Vector2(175, 45)
	back_button.pressed.connect(_close_vr_preview)
	root.add_child(back_button)

	_build_vr_preview_eye(root, Vector2(72, 105), "LEFT EYE", -0.035, profile)
	_build_vr_preview_eye(root, Vector2(658, 105), "RIGHT EYE", 0.035, profile)

	if bool(vr_preview_settings.get("debug_stats", true)):
		vr_preview_stats_label = Label.new()
		vr_preview_stats_label.text = "LOCAL PREVIEW  ·  %d FPS" % Engine.get_frames_per_second()
		vr_preview_stats_label.position = Vector2(865, 666)
		vr_preview_stats_label.size = Vector2(355, 24)
		vr_preview_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		vr_preview_stats_label.add_theme_font_size_override("font_size", 13)
		vr_preview_stats_label.add_theme_color_override("font_color", Color(0.51, 0.69, 0.58))
		root.add_child(vr_preview_stats_label)

	var bottom_hint := Label.new()
	bottom_hint.text = "VISUAL MOCK-UP ONLY  ·  NO HEADSET TRACKING, OPENXR OR REAL DEVICE OPTICS"
	bottom_hint.position = Vector2(45, 666)
	bottom_hint.size = Vector2(780, 24)
	bottom_hint.add_theme_font_size_override("font_size", 12)
	bottom_hint.add_theme_color_override("font_color", Color(0.43, 0.49, 0.56))
	root.add_child(bottom_hint)

func _build_vr_preview_eye(parent: Control, at: Vector2, eye_name: String, eye_offset: float, profile: String) -> void:
	var frame := Panel.new()
	frame.position = at
	frame.size = Vector2(550, 525)
	frame.clip_contents = true
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = Color(0.015, 0.020, 0.027, 1.0)
	frame_style.border_color = Color(0.21, 0.28, 0.36, 1.0)
	frame_style.set_border_width_all(3)
	frame_style.set_corner_radius_all(42 if profile != "QUEST 3" else 32)
	frame.add_theme_stylebox_override("panel", frame_style)
	parent.add_child(frame)

	var viewport_container := SubViewportContainer.new()
	viewport_container.position = Vector2(12, 12)
	viewport_container.size = Vector2(526, 501)
	viewport_container.stretch = true
	frame.add_child(viewport_container)

	var viewport := SubViewport.new()
	viewport.size = Vector2i(800, 760)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport_container.add_child(viewport)
	_build_vr_preview_world(viewport, eye_offset, profile)

	var eye_label := Label.new()
	eye_label.text = eye_name
	eye_label.position = Vector2(20, 17)
	eye_label.size = Vector2(120, 22)
	eye_label.add_theme_font_size_override("font_size", 12)
	eye_label.add_theme_color_override("font_color", Color(0.78, 0.83, 0.88))
	frame.add_child(eye_label)

	if bool(vr_preview_settings.get("floating_hud", true)):
		var hud := Label.new()
		hud.text = "DRIVEMASTER  ·  READY\nSPEED  000 KM/H"
		hud.position = Vector2(27, 55)
		hud.size = Vector2(255, 54)
		hud.add_theme_font_size_override("font_size", 15)
		hud.add_theme_color_override("font_color", Color(0.75, 0.94, 0.79))
		frame.add_child(hud)

	if bool(vr_preview_settings.get("controller_pointer", false)):
		var pointer := Label.new()
		pointer.text = "+"
		pointer.position = Vector2(255, 245)
		pointer.size = Vector2(40, 40)
		pointer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pointer.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		pointer.add_theme_font_size_override("font_size", 29)
		pointer.add_theme_color_override("font_color", Color(0.80, 0.98, 0.84))
		frame.add_child(pointer)

	if bool(vr_preview_settings.get("controller_markers", true)):
		var left_controller := Label.new()
		left_controller.text = "L  CONTROLLER"
		left_controller.position = Vector2(22, 474)
		left_controller.size = Vector2(150, 25)
		left_controller.add_theme_font_size_override("font_size", 11)
		left_controller.add_theme_color_override("font_color", Color(0.72, 0.78, 0.86))
		frame.add_child(left_controller)

		var right_controller := Label.new()
		right_controller.text = "CONTROLLER  R"
		right_controller.position = Vector2(370, 474)
		right_controller.size = Vector2(150, 25)
		right_controller.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		right_controller.add_theme_font_size_override("font_size", 11)
		right_controller.add_theme_color_override("font_color", Color(0.72, 0.78, 0.86))
		frame.add_child(right_controller)

	if bool(vr_preview_settings.get("comfort_vignette", false)):
		var vignette_color := Color(0.0, 0.0, 0.0, 0.42)
		var top_vignette := ColorRect.new()
		top_vignette.color = vignette_color
		top_vignette.position = Vector2(12, 12)
		top_vignette.size = Vector2(526, 34)
		frame.add_child(top_vignette)
		var bottom_vignette := ColorRect.new()
		bottom_vignette.color = vignette_color
		bottom_vignette.position = Vector2(12, 479)
		bottom_vignette.size = Vector2(526, 34)
		frame.add_child(bottom_vignette)
		var left_vignette := ColorRect.new()
		left_vignette.color = vignette_color
		left_vignette.position = Vector2(12, 12)
		left_vignette.size = Vector2(32, 501)
		frame.add_child(left_vignette)
		var right_vignette := ColorRect.new()
		right_vignette.color = vignette_color
		right_vignette.position = Vector2(506, 12)
		right_vignette.size = Vector2(32, 501)
		frame.add_child(right_vignette)

func _build_vr_preview_world(viewport: SubViewport, eye_offset: float, profile: String) -> void:
	var world := Node3D.new()
	viewport.add_child(world)

	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.12, 0.24, 0.40)
	sky_material.sky_horizon_color = Color(0.65, 0.72, 0.79)
	sky_material.ground_bottom_color = Color(0.10, 0.12, 0.13)
	sky_material.ground_horizon_color = Color(0.42, 0.46, 0.48)
	sky.sky_material = sky_material
	environment.sky = sky
	world_environment.environment = environment
	world.add_child(world_environment)

	var sunlight := DirectionalLight3D.new()
	sunlight.rotation_degrees = Vector3(-42, -28, 0)
	sunlight.light_energy = 1.15
	world.add_child(sunlight)

	var camera := Camera3D.new()
	camera.position = Vector3(eye_offset, 1.55, 3.0)
	camera.fov = 92.0 if profile == "QUEST 3" else 88.0
	camera.current = true
	world.add_child(camera)
	vr_preview_cameras.append(camera)

	var ground := MeshInstance3D.new()
	var ground_mesh := PlaneMesh.new()
	ground_mesh.size = Vector2(180, 190)
	ground.mesh = ground_mesh
	ground.position = Vector3(0, -1.08, -78)
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color(0.18, 0.23, 0.18)
	ground_material.roughness = 1.0
	ground.material_override = ground_material
	world.add_child(ground)

	var road := MeshInstance3D.new()
	var road_mesh := PlaneMesh.new()
	road_mesh.size = Vector2(12, 190)
	road.mesh = road_mesh
	road.position = Vector3(0, -1.045, -78)
	var road_material := StandardMaterial3D.new()
	road_material.albedo_color = Color(0.105, 0.12, 0.135)
	road_material.roughness = 0.96
	road.material_override = road_material
	world.add_child(road)

	for dash_index in range(13):
		_add_vr_preview_box(world, Vector3(0.18, 0.025, 3.2), Vector3(0, -1.02, -dash_index * 13.0 - 5.0), Color(0.84, 0.82, 0.68))

	for side in [-1.0, 1.0]:
		_add_vr_preview_box(world, Vector3(0.34, 0.85, 180), Vector3(side * 6.5, -0.58, -78), Color(0.34, 0.37, 0.39))
		for building_index in range(8):
			var building_height := 3.5 + float((building_index * 3) % 5)
			var building_depth := -18.0 - float(building_index) * 19.0
			var building_width := 4.5 + float(building_index % 3)
			var building_color := Color(0.25, 0.30, 0.35) if building_index % 2 == 0 else Color(0.38, 0.36, 0.32)
			_add_vr_preview_box(world, Vector3(building_width, building_height, 7.0), Vector3(side * 15.0, building_height * 0.5 - 1.05, building_depth), building_color)

	# Simple cockpit pieces establish a driver's eye-level viewpoint.
	_add_vr_preview_box(world, Vector3(5.2, 0.48, 1.05), Vector3(0, -0.25, 2.28), Color(0.025, 0.033, 0.042))
	_add_vr_preview_box(world, Vector3(2.8, 0.24, 1.15), Vector3(0, -0.53, 1.22), Color(0.035, 0.043, 0.050))
	var steering_wheel := MeshInstance3D.new()
	var steering_mesh := TorusMesh.new()
	steering_mesh.inner_radius = 0.39
	steering_mesh.outer_radius = 0.47
	steering_wheel.mesh = steering_mesh
	steering_wheel.position = Vector3(0, 0.20, 2.0)
	steering_wheel.rotation_degrees = Vector3(90, 0, 0)
	var wheel_material := StandardMaterial3D.new()
	wheel_material.albedo_color = Color(0.045, 0.052, 0.061)
	wheel_material.metallic = 0.18
	wheel_material.roughness = 0.36
	steering_wheel.material_override = wheel_material
	world.add_child(steering_wheel)

	if bool(vr_preview_settings.get("floating_hud", true)):
		var floating_hud := Label3D.new()
		floating_hud.text = "DRIVEMASTER VR  ·  PREVIEW\n0 KM/H  ·  READY"
		floating_hud.position = Vector3(-2.5, 2.35, -7.0)
		floating_hud.font_size = 34
		floating_hud.modulate = Color(0.70, 0.96, 0.77)
		floating_hud.outline_size = 8
		world.add_child(floating_hud)

func _add_vr_preview_box(parent: Node3D, dimensions: Vector3, at: Vector3, tint: Color) -> void:
	var part := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = dimensions
	part.mesh = box
	part.position = at
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.9
	part.material_override = material
	parent.add_child(part)

func _apply_vr_preview_camera_rotation() -> void:
	for camera in vr_preview_cameras:
		if is_instance_valid(camera):
			camera.rotation_degrees = Vector3(vr_preview_pitch, vr_preview_yaw, 0)

func _close_vr_preview() -> void:
	vr_preview_active = false
	vr_preview_cameras.clear()
	vr_preview_stats_label = null
	if is_instance_valid(vr_preview_root):
		vr_preview_root.queue_free()
	vr_preview_root = null
	if is_instance_valid(developer_lab_root):
		developer_lab_root.visible = true

func _build_garage() -> void:
	preview_car = null
	garage_preview_container = null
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
	garage_preview_container = viewport_container
	var viewport := SubViewport.new()
	# The old 1000x430 off-screen preview was unnecessarily expensive on phones.
	viewport.size = Vector2i(640, 276) if OS.has_feature("mobile") else Vector2i(1000, 430)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.msaa_3d = Viewport.MSAA_DISABLED
	if OS.has_feature("mobile"):
		viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		viewport.scaling_3d_scale = 0.72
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
	key_light.shadow_enabled = not OS.has_feature("mobile")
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
		0
	]
	stats.position = Vector2(18, 344)
	stats.size = Vector2(760, 28)
	stats.add_theme_font_size_override("font_size", 16)
	panel.add_child(stats)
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
	var upgrade_names := ["ENGINE", "HANDLING"]
	var upgrade_kinds := ["engine", "handling"]
	var upgrade_x := [18.0, 278.0]
	for i in range(upgrade_kinds.size()):
		var kind: String = upgrade_kinds[i]
		var level := int(levels[kind])
		var cost := _upgrade_cost(kind, level)
		var upgrade := Button.new()
		upgrade.text = "%s  %d/5\nUPGRADE  $%s" % [upgrade_names[i], level, _format_cash(cost)]
		upgrade.position = Vector2(upgrade_x[i], 455)
		upgrade.size = Vector2(242, 56)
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
	action.position = Vector2(18, 522)
	action.size = Vector2(757, 42)
	action.add_theme_font_size_override("font_size", 19)
	panel.add_child(action)
	_apply_ui_theme(root)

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
	if loaded_upgrades is Dictionary:
		car_upgrades = loaded_upgrades
	if loaded_paints is Dictionary:
		car_paints = loaded_paints
	if loaded_rims is Dictionary:
		car_rims = loaded_rims
	if loaded_kits is Dictionary:
		car_kits = loaded_kits
	developer_mode_enabled = bool(save.get_value("developer", "enabled", false))
	var loaded_profile := str(save.get_value("developer", "preview_profile", "QUEST 3S"))
	if loaded_profile in ["QUEST 2", "QUEST 3", "QUEST 3S"]:
		vr_preview_profile = loaded_profile
	var loaded_preview_settings: Variant = save.get_value("developer", "preview_settings", {})
	if loaded_preview_settings is Dictionary:
		for setting_key in vr_preview_settings.keys():
			if loaded_preview_settings.has(setting_key):
				vr_preview_settings[setting_key] = bool(loaded_preview_settings[setting_key])

func _save_progress() -> void:
	var save := ConfigFile.new()
	save.set_value("career", "cash", wallet)
	save.set_value("garage", "owned", owned_cars)
	save.set_value("garage", "selected", selected_car_index)
	save.set_value("garage", "upgrades", car_upgrades)
	save.set_value("garage", "paints", car_paints)
	save.set_value("garage", "rims", car_rims)
	save.set_value("garage", "kits", car_kits)
	save.set_value("developer", "enabled", developer_mode_enabled)
	save.set_value("developer", "preview_profile", vr_preview_profile)
	save.set_value("developer", "preview_settings", vr_preview_settings)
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
	var defaults := {"engine": 0, "handling": 0}
	var raw: Variant = car_upgrades.get(str(index), {})
	if raw is Dictionary:
		for kind in defaults.keys():
			defaults[kind] = clampi(int(raw.get(kind, 0)), 0, 5)
	return defaults

func _upgrade_cost(kind: String, level: int) -> int:
	var base := 3500
	if kind == "handling":
		base = 3000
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
	game_started = false
	game_result_shown = false
	for child in get_children():
		if child != screen_layer and child != music_player and child != crash_player:
			child.queue_free()
	for child in screen_layer.get_children():
		child.queue_free()
	player = null
	cockpit_view = false
	camera_view_mode = 0
	camera_mode_buttons.clear()
	game_camera = null
	opponents.clear()
	camera_rig = null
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
	for child in get_children():
		if child != screen_layer and child != music_player and child != crash_player:
			child.queue_free()
	for child in screen_layer.get_children():
		child.queue_free()
	cockpit_view = false
	camera_view_mode = 0
	camera_mode_buttons.clear()
	node_beam_mesh = null
	game_camera = null
	current_mode = mode
	game_started = true
	game_result_shown = false
	derby_round_active = false
	reward_paid_this_event = false
	opponent_corner_label = null
	derby_total_opponents = 0
	_build_loading_screen()
	await get_tree().process_frame
	_set_loading_status("BUILDING WORLD  ·  PLEASE WAIT")
	touch_points.clear()
	touch_accel = false
	touch_reverse = false
	steer_axis = 0.0
	race_finished = false
	race_ai_finished = false
	elapsed = 0.0
	opponents.clear()
	await _build_world()
	if not game_started:
		return
	if current_mode == "RACE":
		_set_loading_status("PREPARING RACE ROUTE")
		_build_race_route()
	_set_loading_status("BUILDING PLAYER CAR")
	_build_player()
	await get_tree().process_frame
	if current_mode == "DERBY" or current_mode == "RACE":
		_set_loading_status("BUILDING OPPONENT CARS")
		await _build_opponents()
		if current_mode == "DERBY":
			derby_round_active = opponents.size() > 0
	_set_loading_status("STARTING CAMERA AND CONTROLS")
	_build_camera()
	_build_ui()
	await get_tree().process_frame
	var loading_screen := screen_layer.get_node_or_null("LoadingScreen")
	if is_instance_valid(loading_screen):
		loading_screen.queue_free()

func _physics_process(delta: float) -> void:
	if not game_started or not is_instance_valid(player):
		return
	elapsed += delta
	_drive_player(delta)
	if current_mode == "FREE DRIVE":
		_update_city_runtime_visibility()
	_update_camera(delta)
	_update_hud()
	if developer_ai_enabled:
		for rival in opponents.duplicate():
			if is_instance_valid(rival):
				_drive_ai(rival, delta)
	if not game_started:
		return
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
	city_tiles.clear()
	city_tile_centers.clear()
	city_collision_shapes.clear()
	active_city_collision_index = -1
	_set_loading_status("LOADING CITY MODEL  ·  PLEASE WAIT")
	var city_packed := load("res://assets/environment/city.glb") as PackedScene
	if city_packed == null:
		push_error("DriveMaster city asset is missing or could not be imported; using the legacy generated city.")
		await _build_legacy_free_drive_map()
		return

	var first_city := city_packed.instantiate() as Node3D
	if first_city == null:
		push_error("DriveMaster city GLB did not instantiate as Node3D; using the legacy generated city.")
		await _build_legacy_free_drive_map()
		return
	first_city.name = "NewYorkCity"
	first_city.scale *= CITY_ENVIRONMENT_SCALE
	add_child(first_city)
	_play_city_animations(first_city)

	var city_bounds := _get_city_local_bounds(first_city)
	if city_bounds.size.x <= 0.0 or city_bounds.size.z <= 0.0:
		push_error("DriveMaster city GLB has no usable mesh bounds; using the legacy generated city.")
		first_city.queue_free()
		await _build_legacy_free_drive_map()
		return

	# Derive tile spacing from the imported scene so different city assets
	# connect edge-to-edge without assuming the previous 400 m map dimensions.
	var center_shift := Vector3(-city_bounds.get_center().x * CITY_ENVIRONMENT_SCALE, 0.0, -city_bounds.get_center().z * CITY_ENVIRONMENT_SCALE)
	var tile_step := Vector3(maxf(city_bounds.size.x * CITY_ENVIRONMENT_SCALE, 1.0), 0.0, maxf(city_bounds.size.z * CITY_ENVIRONMENT_SCALE, 1.0))
	first_city.position += center_shift
	_find_city_road_spawn(first_city, city_bounds)
	_configure_city_tile_rendering(first_city)

	_set_loading_status("BUILDING CITY COLLISION  ·  PLEASE WAIT")
	var shared_city_collision := _build_city_collision_shape(first_city)
	if shared_city_collision == null:
		push_error("Could not generate collision geometry for the imported city.")
		first_city.queue_free()
		await _build_legacy_free_drive_map()
		return
	var first_collision := _attach_city_collision(first_city, shared_city_collision)
	city_tiles.append(first_city)
	city_tile_centers.append(Vector3.ZERO)
	city_collision_shapes.append(first_collision)

	# New York City is loaded from the dedicated GitHub Release; included traffic animations are started on the city scene.
	print("DriveMaster loaded New York City; environment scale=", CITY_ENVIRONMENT_SCALE, " spacing=", tile_step, " source mesh bounds=", city_bounds)


func _play_city_animations(city_root: Node3D) -> void:
	var animation_players := city_root.find_children("*", "AnimationPlayer", true, false)
	var started_count := 0
	for item in animation_players:
		var animation_player := item as AnimationPlayer
		if animation_player == null:
			continue
		for animation_name in animation_player.get_animation_list():
			var animation := animation_player.get_animation(animation_name)
			if animation == null or animation.get_track_count() == 0:
				continue
			animation.loop_mode = Animation.LOOP_LINEAR
			animation_player.play(animation_name)
			started_count += 1
			print("City traffic animation started: ", animation_name, " tracks=", animation.get_track_count())
	if started_count == 0:
		push_warning("New York City contains no playable AnimationPlayer tracks on this tile.")


func _find_city_road_spawn(city_root: Node3D, city_bounds: AABB) -> void:
	# Find a flat road surface in the imported city so the player starts on the street.
	var root_inverse := city_root.global_transform.affine_inverse()
	var best_bounds := AABB()
	var best_score := -INF
	var best_found := false
	var best_named_road := false
	for item in city_root.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := item as MeshInstance3D
		if mesh_node == null or mesh_node.mesh == null:
			continue
		var mesh_to_root := root_inverse * mesh_node.global_transform
		var mesh_bounds: AABB = mesh_to_root * mesh_node.mesh.get_aabb()
		var area := mesh_bounds.size.x * mesh_bounds.size.z
		if area < 2.5 or mesh_bounds.size.y > 1.2:
			continue
		var label := str(mesh_node.name).to_lower()
		var ancestor: Node = mesh_node.get_parent()
		while ancestor != null and ancestor != city_root:
			label += " " + str(ancestor.name).to_lower()
			ancestor = ancestor.get_parent()
		var named_road := label.contains("road") or label.contains("street") or label.contains("asphalt") or label.contains("lane") or label.contains("pavement")
		for surface_index in range(mesh_node.mesh.get_surface_count()):
			var material := mesh_node.get_active_material(surface_index)
			if material != null:
				var material_name := material.resource_name.to_lower()
				named_road = named_road or material_name.contains("road") or material_name.contains("street") or material_name.contains("asphalt")
		var center := mesh_bounds.get_center()
		var center_distance := Vector2(center.x - city_bounds.get_center().x, center.z - city_bounds.get_center().z).length()
		var score := area / (1.0 + center_distance * 0.08)
		if named_road:
			score += 1000.0
		elif center.y > city_bounds.position.y + 2.5 or center_distance > maxf(city_bounds.size.x, city_bounds.size.z) * 0.45:
			continue
		if score > best_score:
			best_score = score
			best_bounds = mesh_bounds
			best_named_road = named_road
			best_found = true
	if best_found:
		var road_center := best_bounds.get_center()
		free_drive_spawn_position = city_root.to_global(Vector3(road_center.x, best_bounds.position.y + 1.5 / CITY_ENVIRONMENT_SCALE, road_center.z))
		free_drive_spawn_yaw = PI * 0.5 if best_bounds.size.x > best_bounds.size.z else 0.0
		print("Free-drive spawn selected from ", "named road" if best_named_road else "flat street surface", ": ", free_drive_spawn_position)
	else:
		var fallback_center := city_bounds.get_center()
		free_drive_spawn_position = city_root.to_global(Vector3(fallback_center.x, city_bounds.position.y + 1.5 / CITY_ENVIRONMENT_SCALE, fallback_center.z))
		free_drive_spawn_yaw = 0.0
		push_warning("No road mesh was identified; using the center of the imported city tile as fallback spawn.")

func _get_city_local_bounds(city_root: Node3D) -> AABB:
	var combined := AABB()
	var found_mesh := false
	var root_inverse := city_root.global_transform.affine_inverse()
	for item in city_root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := item as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		var mesh_to_root := root_inverse * mesh_instance.global_transform
		var transformed_bounds: AABB = mesh_to_root * mesh_instance.mesh.get_aabb()
		if not found_mesh:
			combined = transformed_bounds
			found_mesh = true
		else:
			combined = combined.merge(transformed_bounds)
	return combined


func _build_city_collision_shape(city_root: Node3D) -> ConcavePolygonShape3D:
	var all_faces := PackedVector3Array()
	var root_inverse := city_root.global_transform.affine_inverse()
	for item in city_root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := item as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		var mesh_faces := mesh_instance.mesh.get_faces()
		if mesh_faces.is_empty():
			continue
		var mesh_to_root := root_inverse * mesh_instance.global_transform
		for vertex in mesh_faces:
			all_faces.append(mesh_to_root * vertex)
	if all_faces.size() < 3:
		return null
	var collision := ConcavePolygonShape3D.new()
	collision.set_faces(all_faces)
	return collision


func _attach_city_collision(city_root: Node3D, shared_shape: ConcavePolygonShape3D) -> CollisionShape3D:
	var city_body := StaticBody3D.new()
	city_body.name = "CityCollision"
	city_body.collision_layer = 1
	city_body.collision_mask = 0
	city_root.add_child(city_body)
	var collision_node := CollisionShape3D.new()
	collision_node.name = "CityMeshCollider"
	collision_node.shape = shared_shape
	city_body.add_child(collision_node)
	return collision_node


func _configure_city_tile_rendering(city_root: Node3D) -> void:
	if not OS.has_feature("mobile"):
		return
	# Keep every imported city mesh visible at all distances. Only disable
	# static-mesh shadows on mobile; distance culling made the map vanish.
	for item in city_root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := item as MeshInstance3D
		if mesh_instance == null:
			continue
		mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _update_city_runtime_visibility() -> void:
	if city_tiles.is_empty() or not is_instance_valid(player):
		return
	var position := player.global_position
	var closest_index := 0
	var closest_distance := INF
	for i in range(city_tiles.size()):
		var center: Vector3 = city_tile_centers[i]
		var dx := position.x - center.x
		var dz := position.z - center.z
		var distance_squared := dx * dx + dz * dz
		if distance_squared < closest_distance:
			closest_distance = distance_squared
			closest_index = i
		# Never hide a city tile based on distance; keep the complete map visible.
		city_tiles[i].visible = true
	if closest_index != active_city_collision_index:
		for i in range(city_collision_shapes.size()):
			var shape := city_collision_shapes[i]
			if is_instance_valid(shape):
				shape.set_deferred("disabled", i != closest_index)
		active_city_collision_index = closest_index


func _build_legacy_free_drive_map() -> void:
	# Minimal safe fallback if the imported city asset cannot be loaded.
	# The normal path loads one imported city scene.
	var fallback_floor := StaticBody3D.new()
	fallback_floor.name = "LegacyFallbackFloor"
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(800.0, 800.0)
	floor_mesh.mesh = plane
	var floor_material := StandardMaterial3D.new()
	floor_material.albedo_color = Color(0.12, 0.14, 0.15)
	floor_material.roughness = 0.92
	floor_mesh.material_override = floor_material
	fallback_floor.add_child(floor_mesh)
	var floor_collider := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(800.0, 1.0, 800.0)
	floor_collider.shape = floor_shape
	floor_collider.position.y = -0.5
	fallback_floor.add_child(floor_collider)
	add_child(fallback_floor)
	await get_tree().process_frame


func _add_city_building(center: Vector3, width: float, height: float, depth: float, style: int, building_materials: Array[StandardMaterial3D], glass: StandardMaterial3D, window_transforms: Array[Transform3D]) -> void:
	var material: StandardMaterial3D = building_materials[style]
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
		for side_col in range(maxi(1, int(depth / 5.0))):
			var z := -depth * 0.5 + 2.5 + side_col * 5.0
			window_transforms.append(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(center.x - width * 0.501, y, center.z + z)))
			window_transforms.append(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(center.x + width * 0.501, y, center.z + z)))
	# Add a lit ground-floor storefront, an illuminated sign and a rooftop service block.
	var storefront := MeshInstance3D.new()
	var storefront_mesh := BoxMesh.new()
	storefront_mesh.size = Vector3(width * 0.76, 2.25, 0.20)
	storefront.mesh = storefront_mesh
	storefront.position = Vector3(0, -height * 0.5 + 1.55, -depth * 0.5 - 0.15)
	storefront.material_override = glass
	building.add_child(storefront)
	var sign_mesh := BoxMesh.new()
	sign_mesh.size = Vector3(width * 0.58, 0.48, 0.16)
	var sign := MeshInstance3D.new()
	sign.mesh = sign_mesh
	sign.position = Vector3(0, -height * 0.5 + 3.05, -depth * 0.5 - 0.18)
	var sign_material := StandardMaterial3D.new()
	sign_material.albedo_color = [Color(0.12, 0.66, 0.48), Color(0.78, 0.48, 0.16), Color(0.22, 0.48, 0.78), Color(0.68, 0.25, 0.28)][style]
	sign_material.emission_enabled = true
	sign_material.emission = sign_material.albedo_color
	sign_material.emission_energy_multiplier = 0.45
	sign.material_override = sign_material
	building.add_child(sign)
	var roof_unit := MeshInstance3D.new()
	var roof_mesh := BoxMesh.new()
	roof_mesh.size = Vector3(width * 0.28, 1.8, depth * 0.28)
	roof_unit.mesh = roof_mesh
	roof_unit.position = Vector3(width * 0.20, height * 0.5 + 0.9, depth * 0.14)
	roof_unit.material_override = building_materials[(style + 1) % building_materials.size()]
	building.add_child(roof_unit)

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
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = 1.18
	env.ambient_light_color = Color(0.78, 0.82, 0.90)
	env.ambient_light_color = Color(0.82, 0.88, 1.0)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.16
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.04
	env.adjustment_saturation = 1.14
	env.fog_enabled = not OS.has_feature("mobile")
	env.fog_light_color = Color(0.54, 0.63, 0.72)
	env.fog_density = 0.0012
	env.fog_sky_affect = 0.22
	env.glow_enabled = true
	env.glow_intensity = 0.28
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.25
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_energy = 1.72
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0 if OS.has_feature("mobile") else 150.0
	sun.shadow_bias = 0.035
	sun.shadow_normal_bias = 1.6
	add_child(sun)
	var fill_light := DirectionalLight3D.new()
	fill_light.rotation_degrees = Vector3(-24, 152, 0)
	fill_light.light_color = Color(0.60, 0.76, 1.0)
	fill_light.light_energy = 0.32
	fill_light.shadow_enabled = false
	add_child(fill_light)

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

func _apply_vehicle_world_scale(car: RigidBody3D) -> void:
	# Godot does not support scaling a RigidBody3D reliably. Scale its visual
	# hierarchy separately and resize each box collider explicitly instead.
	var visual_root := Node3D.new()
	visual_root.name = "VehicleVisualRoot"
	car.add_child(visual_root)
	var children := car.get_children()
	var scaled_colliders := 0
	for child in children:
		if child == visual_root:
			continue
		if child is CollisionShape3D:
			var collision := child as CollisionShape3D
			collision.position *= VEHICLE_VISUAL_SCALE
			if collision.shape is BoxShape3D:
				var box := (collision.shape as BoxShape3D).duplicate() as BoxShape3D
				box.size *= VEHICLE_VISUAL_SCALE
				collision.shape = box
				scaled_colliders += 1
		elif child is Node3D and not (child is AudioStreamPlayer3D):
			child.reparent(visual_root, false)
	visual_root.scale = Vector3.ONE * VEHICLE_VISUAL_SCALE
	car.set_meta("vehicle_visual_root", visual_root)
	car.set_meta("vehicle_world_scale", VEHICLE_VISUAL_SCALE)
	print("Vehicle world scale applied: ", car.name, " visual_scale=", VEHICLE_VISUAL_SCALE, " box_colliders=", scaled_colliders)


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
	# Keep the physics body at unit scale; vehicle visuals and colliders are
	# resized explicitly after construction because RigidBody3D scaling is unsupported.
	car.mass = float(profile["mass"])
	car.gravity_scale = 1.0
	car.linear_damp = 0.12
	car.angular_damp = 0.38
	car.continuous_cd = true
	car.position = at
	car.contact_monitor = true
	car.max_contacts_reported = 12
	car.collision_layer = 1
	car.collision_mask = 1
	# Garage previews are visual-only and do not create physics colliders.
	if parent != null:
		car.freeze = true
		car.gravity_scale = 0.0
		car.contact_monitor = false
		car.max_contacts_reported = 0
		car.continuous_cd = false
		car.collision_layer = 0
		car.collision_mask = 0
		parent.add_child(car)
		_build_garage_preview_visual(car, profile_index, car_length, car_width, cabin_width, cabin_length)
		_apply_vehicle_world_scale(car)
		return car
	# One stable chassis collider remains for ordinary vehicle/world collision detection.
	var chassis_collision := CollisionShape3D.new()
	var chassis_shape := BoxShape3D.new()
	chassis_shape.size = Vector3(car_width + 0.10, 0.82, car_length + 0.10)
	chassis_collision.shape = chassis_shape
	chassis_collision.position = Vector3(0, 0.66, 0)
	car.add_child(chassis_collision)
	car.set_meta("chassis_collision", chassis_collision)

	if parent == null:
		add_child(car)
	else:
		parent.add_child(car)

	var body_mesh := MeshInstance3D.new()
	var generated_shell := _create_body_shell(car_width, car_length)
	if generated_shell == null or generated_shell.get_surface_count() == 0:
		# Visible fallback keeps cars renderable even if procedural shell generation fails.
		var fallback_shell := BoxMesh.new()
		fallback_shell.size = Vector3(car_width, 0.72, car_length)
		generated_shell = ArrayMesh.new()
		var fallback_tool := SurfaceTool.new()
		fallback_tool.create_from(fallback_shell, 0)
		generated_shell = fallback_tool.commit()
	body_mesh.mesh = generated_shell
	var paint_material := StandardMaterial3D.new()
	paint_material.albedo_color = paint
	paint_material.metallic = 0.74
	paint_material.roughness = 0.19
	paint_material.clearcoat_enabled = true
	paint_material.clearcoat = 0.78
	paint_material.clearcoat_roughness = 0.18
	paint_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	body_mesh.material_override = paint_material
	body_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	car.add_child(body_mesh)
	car.set_meta("body_mesh", body_mesh)
	var upgrade_levels := _get_upgrade_levels(profile_index) if is_player else {"engine": 0, "handling": 0}
	var engine_level := int(upgrade_levels.get("engine", 0))
	var handling_level := int(upgrade_levels.get("handling", 0))
	car.set_meta("top_speed", float(profile["max_speed"]) + float(engine_level) * 1.5)
	car.set_meta("acceleration", float(profile["acceleration"]) + float(engine_level) * 1.25)
	car.set_meta("handling", float(profile["handling"]) + float(handling_level) * 0.20)
	car.set_meta("car_index", profile_index)

	# Sculpted upper body panels give each procedural car a more finished silhouette.
	var vehicle_class := str(profile.get("class", "")).to_upper()
	var hood_height := 0.76 if vehicle_class.contains("SUPERCAR") or vehicle_class.contains("HYPER") else 0.79
	_add_car_panel(car, Vector3(0, hood_height, -car_length * 0.29), Vector3(car_width * 0.94, 0.24, car_length * 0.39), paint, 0.58)
	_add_car_panel(car, Vector3(0, 0.75, car_length * 0.32), Vector3(car_width * 0.92, 0.25, car_length * 0.30), paint, 0.58)
	# Raised wheel-arch shoulders and lower sill pieces add volume without Blender meshes.
	for side in [-1.0, 1.0]:
		for wheel_z in [-car_length * 0.32, car_length * 0.32]:
			_add_ellipsoid_panel(car, Vector3(side * car_width * 0.43, 0.76, wheel_z), Vector3(0.17, 0.22, 0.58), paint.lightened(0.035), 0.48, true)
		_add_car_panel(car, Vector3(side * car_width * 0.49, 0.51, 0.02), Vector3(0.12, 0.13, car_length * 0.56), paint.darkened(0.18), 0.45)
	# Open cabin frame: transparent panes stay visible instead of being hidden by a solid cabin block.
	for side in [-1.0, 1.0]:
		_add_car_panel(car, Vector3(side * cabin_width * 0.49, 1.14, -cabin_length * 0.45), Vector3(0.12, cabin_height * 1.78, 0.13), paint.darkened(0.08), 0.35)
		_add_car_panel(car, Vector3(side * cabin_width * 0.49, 1.14, cabin_length * 0.45), Vector3(0.12, cabin_height * 1.78, 0.13), paint.darkened(0.08), 0.35)
		_add_car_panel(car, Vector3(side * cabin_width * 0.49, 1.12, 0.0), Vector3(0.11, cabin_height * 1.68, 0.11), paint.darkened(0.08), 0.35)
		_add_car_panel(car, Vector3(side * cabin_width * 0.50, 0.79, -0.06), Vector3(0.12, 0.26, cabin_length * 0.88), paint.darkened(0.10), 0.35)
	_add_car_panel(car, Vector3(0, 1.11 + cabin_height * 0.88, -0.06), Vector3(cabin_width * 0.91, 0.075, cabin_length * 0.91), paint.lightened(0.08), 0.42)
	for side in [-1.0, 1.0]:
		_add_car_panel(car, Vector3(side * car_width * 0.48, 0.64, 0.0), Vector3(0.10, 0.18, car_length * 0.34), Color(0.10, 0.12, 0.14), 0.72)
		_add_car_panel(car, Vector3(side * car_width * 0.33, 0.77, -car_length * 0.48), Vector3(0.25, 0.12, 0.07), Color(0.88, 0.94, 1.0), 0.10, true)
		_add_car_panel(car, Vector3(side * car_width * 0.33, 0.77, car_length * 0.48), Vector3(0.25, 0.11, 0.07), Color(0.90, 0.035, 0.018), 0.10, true)

	# Distinct body details by vehicle class, using only primitive meshes.
	if vehicle_class.contains("PICKUP"):
		for side in [-1.0, 1.0]:
			_add_car_panel(car, Vector3(side * car_width * 0.43, 0.91, car_length * 0.31), Vector3(0.09, 0.42, car_length * 0.29), paint.darkened(0.08), 0.42)
		_add_car_panel(car, Vector3(0, 0.86, car_length * 0.46), Vector3(car_width * 0.86, 0.38, 0.10), paint, 0.48)
		_add_car_panel(car, Vector3(0, 0.67, car_length * 0.28), Vector3(car_width * 0.72, 0.035, car_length * 0.27), Color(0.12, 0.14, 0.15), 0.72)
	elif vehicle_class.contains("ROADSTER"):
		_add_car_panel(car, Vector3(0, 1.10 + cabin_height * 0.84, 0.02), Vector3(cabin_width * 0.82, 0.045, cabin_length * 0.54), Color(0.055, 0.065, 0.075), 0.48)
	elif vehicle_class.contains("SUPERCAR") or vehicle_class.contains("HYPER") or vehicle_class.contains("EXOTIC"):
		_add_car_panel(car, Vector3(0, 0.48, -car_length * 0.48), Vector3(car_width * 0.76, 0.13, 0.20), Color(0.035, 0.045, 0.055), 0.82)
		_add_car_panel(car, Vector3(0, 0.98, car_length * 0.45), Vector3(car_width * 0.72, 0.055, 0.12), paint, 0.7)
	else:
		# Sedan and hatchback door handles and central door seams.
		for side in [-1.0, 1.0]:
			for door_z in [-cabin_length * 0.22, cabin_length * 0.30]:
				_add_car_panel(car, Vector3(side * (cabin_width * 0.51 + 0.012), 0.91, door_z), Vector3(0.035, 0.035, 0.20), Color(0.12, 0.14, 0.16), 0.78)
	# Front fascia: paired glassy lamps, grille slats and rear light bars.
	for side in [-1.0, 1.0]:
		_add_ellipsoid_panel(car, Vector3(side * car_width * 0.34, 0.76, -car_length * 0.515), Vector3(0.23, 0.14, 0.075), Color(0.78, 0.88, 1.0), 0.28, false, true)
		_add_ellipsoid_panel(car, Vector3(side * car_width * 0.34, 0.76, car_length * 0.515), Vector3(0.22, 0.105, 0.07), Color(0.95, 0.035, 0.018), 0.18, true, true)
	for grille_line in range(4):
		_add_car_panel(car, Vector3(0, 0.56 + grille_line * 0.045, -car_length * 0.532), Vector3(car_width * 0.43, 0.018, 0.035), Color(0.30, 0.34, 0.38), 0.82)
	# Four separate wheel assemblies allow visible steering and rotation.
	var wheel_pivots: Array[Node3D] = []
	var wheel_spinners: Array[Node3D] = []
	for x in [-car_width * 0.51, car_width * 0.51]:
		for z in [-car_length * 0.32, car_length * 0.32]:
			var wheel_pivot := Node3D.new()
			wheel_pivot.position = Vector3(x, 0.42, z)
			car.add_child(wheel_pivot)
			var spinner := Node3D.new()
			wheel_pivot.add_child(spinner)
			var tire := MeshInstance3D.new()
			var tire_mesh := CylinderMesh.new()
			tire_mesh.radial_segments = 20
			tire_mesh.top_radius = 0.39
			tire_mesh.bottom_radius = 0.39
			tire_mesh.height = 0.30
			tire.mesh = tire_mesh
			tire.rotation_degrees.z = 90
			var rubber := StandardMaterial3D.new()
			rubber.albedo_color = Color(0.025, 0.027, 0.03)
			rubber.roughness = 0.96
			tire.material_override = rubber
			spinner.add_child(tire)
			var hub := MeshInstance3D.new()
			var hub_mesh := CylinderMesh.new()
			hub_mesh.radial_segments = 16
			hub_mesh.top_radius = 0.19
			hub_mesh.bottom_radius = 0.19
			hub_mesh.height = 0.31
			hub.mesh = hub_mesh
			hub.rotation_degrees.z = 90
			var hub_mat := StandardMaterial3D.new()
			hub_mat.albedo_color = _get_rim_color(profile_index)
			hub_mat.metallic = 0.82
			hub_mat.roughness = 0.25
			hub.material_override = hub_mat
			spinner.add_child(hub)
			for spoke_index in range(5):
				var spoke := MeshInstance3D.new()
				var spoke_mesh := BoxMesh.new()
				spoke_mesh.size = Vector3(0.045, 0.26, 0.05)
				spoke.mesh = spoke_mesh
				spoke.position = Vector3(0, 0, 0)
				spoke.rotation.x = TAU * float(spoke_index) / 5.0
				spoke.material_override = hub_mat
				spinner.add_child(spoke)
			wheel_pivots.append(wheel_pivot)
			wheel_spinners.append(spinner)
	car.set_meta("wheel_pivots", wheel_pivots)
	car.set_meta("wheel_spinners", wheel_spinners)
	car.set_meta("wheel_spin", 0.0)

	# Simple cabin interior: dashboard, seats, steering wheel and three pedals.
	var interior_dark := Color(0.035, 0.043, 0.052)
	_add_car_panel(car, Vector3(0, 0.91, -0.47), Vector3(cabin_width * 0.94, 0.16, 0.30), interior_dark, 0.18)
	for seat_x in [-cabin_width * 0.27, cabin_width * 0.27]:
		_add_car_panel(car, Vector3(seat_x, 0.91, 0.22), Vector3(0.42, 0.68, 0.42), Color(0.07, 0.08, 0.09), 0.12)
		_add_car_panel(car, Vector3(seat_x, 1.20, 0.38), Vector3(0.42, 0.42, 0.16), Color(0.08, 0.09, 0.10), 0.12)
	var steering_wheel_visual := MeshInstance3D.new()
	var steering_ring := TorusMesh.new()
	steering_ring.inner_radius = 0.16
	steering_ring.outer_radius = 0.205
	steering_wheel_visual.mesh = steering_ring
	steering_wheel_visual.position = Vector3(-0.31, 1.12, -0.13)
	steering_wheel_visual.material_override = _make_simple_material(Color(0.018, 0.022, 0.027), 0.28)
	car.add_child(steering_wheel_visual)
	car.set_meta("steering_wheel_visual", steering_wheel_visual)
	var pedal_visuals: Array[Node3D] = []
	for pedal_index in range(3):
		var pedal := MeshInstance3D.new()
		var pedal_mesh := BoxMesh.new()
		pedal_mesh.size = Vector3(0.13, 0.055, 0.19)
		pedal.mesh = pedal_mesh
		pedal.position = Vector3(-0.22 + pedal_index * 0.22, 0.59, 0.47)
		pedal.rotation.x = -0.22
		pedal.material_override = _make_simple_material(Color(0.30, 0.33, 0.36), 0.72)
		car.add_child(pedal)
		pedal_visuals.append(pedal)
	car.set_meta("pedal_visuals", pedal_visuals)

	# Headlamp housings and real spotlights; only the player's lights are switchable.
	var headlight_nodes: Array[SpotLight3D] = []
	for side in [-1.0, 1.0]:
		var lamp := SpotLight3D.new()
		lamp.position = Vector3(side * car_width * 0.33, 0.80, -car_length * 0.525)
		lamp.rotation_degrees = Vector3(0, 0, 0)
		lamp.light_color = Color(0.82, 0.91, 1.0)
		lamp.light_energy = 8.5
		lamp.spot_range = 58.0
		lamp.spot_angle = 46.0
		lamp.spot_attenuation = 0.82
		lamp.visible = is_player and headlights_enabled
		car.add_child(lamp)
		headlight_nodes.append(lamp)
	car.set_meta("headlight_nodes", headlight_nodes)
	# Grille, intake, mirrors, door seams and aerodynamic trim.
	var dark_trim := Color(0.025, 0.032, 0.04)
	_add_car_panel(car, Vector3(0, 0.59, -car_length * 0.525), Vector3(car_width * 0.48, 0.19, 0.07), dark_trim, 0.45)
	_add_car_panel(car, Vector3(0, 0.48, -car_length * 0.54), Vector3(car_width * 0.72, 0.09, 0.12), Color(0.10, 0.12, 0.14), 0.85)
	_add_car_panel(car, Vector3(0, 0.50, car_length * 0.535), Vector3(car_width * 0.72, 0.09, 0.12), Color(0.10, 0.12, 0.14), 0.85)
	for side in [-1.0, 1.0]:
		_add_car_panel(car, Vector3(side * car_width * 0.52, 1.02, -0.30), Vector3(0.20, 0.10, 0.16), paint, 0.65)
		_add_car_panel(car, Vector3(side * car_width * 0.53, 0.96, -0.30), Vector3(0.11, 0.08, 0.10), dark_trim, 0.82)
		_add_car_panel(car, Vector3(side * car_width * 0.505, 0.78, 0.02), Vector3(0.035, 0.025, 0.42), dark_trim, 0.75)
	# Glazing is fitted inside the cabin frame, not floating outside it.
	var glass_material := StandardMaterial3D.new()
	glass_material.albedo_color = Color(0.075, 0.16, 0.21, 0.78)
	glass_material.metallic = 0.18
	glass_material.roughness = 0.16
	glass_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var glass_center_y := 1.12 + cabin_height * 0.12
	var glass_height := cabin_height * 1.36
	var windshield := MeshInstance3D.new()
	var windshield_mesh := BoxMesh.new()
	windshield_mesh.size = Vector3(cabin_width * 0.88, glass_height, 0.045)
	windshield.mesh = windshield_mesh
	windshield.position = Vector3(0, glass_center_y, -cabin_length * 0.455)
	windshield.rotation.x = deg_to_rad(-12)
	windshield.material_override = glass_material
	car.add_child(windshield)
	var rear_glass := MeshInstance3D.new()
	var rear_mesh := BoxMesh.new()
	rear_mesh.size = Vector3(cabin_width * 0.84, glass_height * 0.92, 0.045)
	rear_glass.mesh = rear_mesh
	rear_glass.position = Vector3(0, glass_center_y, cabin_length * 0.455)
	rear_glass.rotation.x = deg_to_rad(12)
	rear_glass.material_override = glass_material
	car.add_child(rear_glass)
	for side in [-1.0, 1.0]:
		var side_window := MeshInstance3D.new()
		var window_mesh := BoxMesh.new()
		window_mesh.size = Vector3(0.035, glass_height * 0.96, cabin_length * 0.78)
		side_window.mesh = window_mesh
		side_window.position = Vector3(side * cabin_width * 0.455, glass_center_y, 0.0)
		side_window.material_override = glass_material
		car.add_child(side_window)
		_add_car_panel(car, Vector3(side * car_width * 0.505, 0.72, 0.0), Vector3(0.028, 0.028, 0.62), Color(0.76, 0.79, 0.82), 0.82)
		_add_car_panel(car, Vector3(side * car_width * 0.53, 0.96, -0.30), Vector3(0.20, 0.12, 0.18), paint, 0.55)
	for vent in range(4):
		_add_car_panel(car, Vector3(-0.31 + vent * 0.205, 0.93, -car_length * 0.29), Vector3(0.075, 0.02, 0.38), dark_trim, 0.62)
	# Body kits are applied per vehicle and saved per player-owned car.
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


	# Functional-looking exterior details shared by every vehicle class.
	# Door handles are added outside the class-specific styling so sports cars get them too.
	for side in [-1.0, 1.0]:
		for door_z in [-cabin_length * 0.22, cabin_length * 0.30]:
			_add_car_panel(car, Vector3(side * (cabin_width * 0.51 + 0.018), 0.91, door_z), Vector3(0.035, 0.045, 0.19), Color(0.16, 0.18, 0.20), 0.82)
		# Mirror glass inset and small indicator strip.
		_add_car_panel(car, Vector3(side * (car_width * 0.535 + 0.012), 1.02, -0.30), Vector3(0.018, 0.065, 0.115), Color(0.12, 0.19, 0.23), 0.72)
		_add_car_panel(car, Vector3(side * (car_width * 0.505), 0.88, -0.30), Vector3(0.12, 0.025, 0.07), Color(0.82, 0.84, 0.86), 0.35, true)
	# A visible blocky engine assembly sits beneath the front hood (negative Z).
	var engine_block := MeshInstance3D.new()
	var engine_block_mesh := BoxMesh.new()
	engine_block_mesh.size = Vector3(car_width * 0.43, 0.31, minf(1.05, car_length * 0.25))
	engine_block.mesh = engine_block_mesh
	engine_block.position = Vector3(0, 0.76, -car_length * 0.285)
	engine_block.material_override = _make_simple_material(Color(0.17, 0.19, 0.21), 0.72)
	engine_block.name = "EngineBlock"
	car.add_child(engine_block)
	var engine_head := MeshInstance3D.new()
	var engine_head_mesh := BoxMesh.new()
	engine_head_mesh.size = Vector3(car_width * 0.30, 0.12, minf(0.72, car_length * 0.18))
	engine_head.mesh = engine_head_mesh
	engine_head.position = engine_block.position + Vector3(0, 0.205, 0)
	engine_head.material_override = _make_simple_material(Color(0.34, 0.37, 0.40), 0.84)
	engine_head.name = "EngineHead"
	car.add_child(engine_head)
	# Intake cover and paired cylinder-bank details make the engine recognizable.
	var engine_cover := MeshInstance3D.new()
	var engine_cover_mesh := BoxMesh.new()
	engine_cover_mesh.size = Vector3(car_width * 0.22, 0.055, minf(0.48, car_length * 0.13))
	engine_cover.mesh = engine_cover_mesh
	engine_cover.position = engine_head.position + Vector3(0, 0.087, 0)
	engine_cover.material_override = _make_simple_material(Color(0.055, 0.065, 0.075), 0.58)
	engine_cover.name = "EngineCover"
	car.add_child(engine_cover)
	for engine_side in [-1.0, 1.0]:
		var bank := MeshInstance3D.new()
		var bank_mesh := BoxMesh.new()
		bank_mesh.size = Vector3(car_width * 0.075, 0.09, minf(0.62, car_length * 0.16))
		bank.mesh = bank_mesh
		bank.position = engine_block.position + Vector3(engine_side * car_width * 0.15, 0.13, 0)
		bank.material_override = _make_simple_material(Color(0.42, 0.44, 0.46), 0.88)
		bank.name = "EngineCylinderBank"
		car.add_child(bank)
	# Rear trunk lid seam, latch and plate recess.
	_add_car_panel(car, Vector3(0, 0.895, car_length * 0.385), Vector3(car_width * 0.66, 0.018, 0.025), Color(0.075, 0.082, 0.09), 0.58)
	_add_car_panel(car, Vector3(0, 0.72, car_length * 0.505), Vector3(0.32, 0.10, 0.025), Color(0.12, 0.14, 0.16), 0.72)
	# Reinforced front and rear bumper skins are deformable with the body.
	_add_car_panel(car, Vector3(0, 0.47, -car_length * 0.535), Vector3(car_width * 0.90, 0.15, 0.16), paint.darkened(0.12), 0.52)
	_add_car_panel(car, Vector3(0, 0.47, car_length * 0.535), Vector3(car_width * 0.90, 0.15, 0.16), paint.darkened(0.12), 0.52)

	_add_car_panel(car, Vector3(0, 0.44, -car_length * 0.51), Vector3(car_width + 0.18, 0.16, 0.20), Color(0.16, 0.18, 0.20), 0.82)
	_add_car_panel(car, Vector3(0, 0.44, car_length * 0.51), Vector3(car_width + 0.18, 0.16, 0.20), Color(0.16, 0.18, 0.20), 0.82)
	var engine_audio := AudioStreamPlayer3D.new()
	engine_audio.name = "EngineAudio"
	engine_audio.stream = engine_stream
	engine_audio.unit_size = 8.0
	engine_audio.max_distance = 75.0
	engine_audio.volume_db = -24.0
	car.add_child(engine_audio)
	engine_audio.play()
	car.set_meta("engine_audio", engine_audio)
	# The custom BMW uses the exported GLB for its exterior while retaining this
	# vehicle body's existing physics, collision zones, engine and controls.
	if profile_index == 0:
		var bmw_scene := load("res://assets/cars/custom_bmw.glb") as PackedScene
		var imported_model_usable := false
		if bmw_scene != null:
			var bmw_model := bmw_scene.instantiate() as Node3D
			if bmw_model != null:
				bmw_model.name = "CustomBMWVisual"
				car.add_child(bmw_model)
				imported_model_usable = _fit_imported_car_model(bmw_model, car_length, car_width)
				if imported_model_usable:
					car.set_meta("custom_model", bmw_model)
					_generate_bmw_structure_from_model(car, bmw_model)
					# The imported BMW already contains its own wheels and exterior.
					# Hide the old procedural shell, interior and wheel assemblies.
					for visual in car.get_children():
						# Never hide the imported model root, even if a future GLB
						# export makes that root itself a MeshInstance3D.
						if visual is MeshInstance3D and visual != bmw_model:
							visual.visible = false
					# The Blender source may carry hidden flags on parent empties or
					# mesh nodes. The vehicle-only GLB should render as one hierarchy.
					var visibility_stack: Array[Node] = [bmw_model]
					while not visibility_stack.is_empty():
						var model_node: Node = visibility_stack.pop_back()
						if model_node is Node3D:
							(model_node as Node3D).visible = true
						for model_child in model_node.get_children():
							visibility_stack.append(model_child)
					for wheel_pivot in car.get_meta("wheel_pivots", []):
						if wheel_pivot is Node3D:
							wheel_pivot.visible = false
					car.set_meta("custom_wheels_disabled", true)
					_darken_bmw_wheels(bmw_model)
					var hidden_wipers := _hide_bmw_wiper(bmw_model)
					car.set_meta("bmw_hidden_wipers", hidden_wipers)
					var glass_count := _configure_bmw_glass(bmw_model)
					car.set_meta("bmw_transparent_glass_surfaces", glass_count)
					_add_bmw_interior(car, cabin_width, cabin_length)
				else:
					bmw_model.queue_free()
		if not imported_model_usable:
			push_warning("Custom BMW GLB is missing usable 3D body geometry. Keeping the complete DriveMaster body visible instead.")
	elif profile_index == 1:
		var gt3_scene := load("res://assets/cars/bmw_m4_gt3.glb") as PackedScene
		var gt3_model_usable := false
		if gt3_scene != null:
			var gt3_model := gt3_scene.instantiate() as Node3D
			if gt3_model != null:
				gt3_model.name = "BMWM4GT3Visual"
				car.add_child(gt3_model)
				gt3_model_usable = _fit_imported_car_model(gt3_model, car_length, car_width)
				if gt3_model_usable:
					car.set_meta("custom_model", gt3_model)
					car.set_meta("gt3_model", true)
					_generate_bmw_structure_from_model(car, gt3_model, 80)
					# The GT3 GLB includes its own body, cockpit and wheel assemblies.
					# Keep DriveMaster's chassis/physics but hide duplicate procedural visuals.
					for visual in car.get_children():
						if visual is MeshInstance3D and visual != gt3_model:
							visual.visible = false
					var visibility_stack: Array[Node] = [gt3_model]
					while not visibility_stack.is_empty():
						var model_node: Node = visibility_stack.pop_back()
						if model_node is Node3D:
							(model_node as Node3D).visible = true
						for model_child in model_node.get_children():
							visibility_stack.append(model_child)
					for wheel_pivot in car.get_meta("wheel_pivots", []):
						if wheel_pivot is Node3D:
							wheel_pivot.visible = false
					car.set_meta("custom_wheels_disabled", true)
					var glass_count := _configure_imported_car_glass(gt3_model)
					car.set_meta("gt3_transparent_glass_surfaces", glass_count)
				else:
					gt3_model.queue_free()
		if not gt3_model_usable:
			push_warning("BMW M4 GT3 GLB is missing or has no usable vehicle geometry. Keeping the DriveMaster fallback body visible.")
	elif profile_index == 2:
		var ssc_scene := load("res://assets/cars/ssc_ultimate_aero_tt.glb") as PackedScene
		var ssc_model_usable := false
		if ssc_scene != null:
			var ssc_model := ssc_scene.instantiate() as Node3D
			if ssc_model != null:
				ssc_model.name = "SSCUltimateAeroTTVisual"
				car.add_child(ssc_model)
				ssc_model_usable = _fit_imported_car_model(ssc_model, car_length, car_width)
				if ssc_model_usable:
					car.set_meta("custom_model", ssc_model)
					car.set_meta("ssc_model", true)
					_generate_bmw_structure_from_model(car, ssc_model, 80)
					for visual in car.get_children():
						if visual is MeshInstance3D and visual != ssc_model:
							visual.visible = false
					var visibility_stack: Array[Node] = [ssc_model]
					while not visibility_stack.is_empty():
						var model_node: Node = visibility_stack.pop_back()
						if model_node is Node3D:
							(model_node as Node3D).visible = true
						for model_child in model_node.get_children():
							visibility_stack.append(model_child)
					for wheel_pivot in car.get_meta("wheel_pivots", []):
						if wheel_pivot is Node3D:
							wheel_pivot.visible = false
					car.set_meta("custom_wheels_disabled", true)
					var glass_count := _configure_imported_car_glass(ssc_model)
					car.set_meta("ssc_transparent_glass_surfaces", glass_count)
				else:
					ssc_model.queue_free()
		if not ssc_model_usable:
			push_warning("SSC Ultimate Aero TT GLB is missing or has no usable vehicle geometry. Keeping the DriveMaster fallback body visible.")
	_apply_vehicle_world_scale(car)
	car.body_entered.connect(_on_car_collision.bind(car))
	return car


func _build_garage_preview_visual(car: RigidBody3D, profile_index: int, car_length: float, car_width: float, cabin_width: float, cabin_length: float) -> void:
	var asset_path := "res://assets/cars/custom_bmw.glb"
	if profile_index == 1:
		asset_path = "res://assets/cars/bmw_m4_gt3.glb"
	elif profile_index == 2:
		asset_path = "res://assets/cars/ssc_ultimate_aero_tt.glb"
	var packed := load(asset_path) as PackedScene
	if packed == null:
		var fallback := MeshInstance3D.new()
		var fallback_mesh := BoxMesh.new()
		fallback_mesh.size = Vector3(car_width, 1.1, car_length)
		fallback.mesh = fallback_mesh
		var fallback_material := StandardMaterial3D.new()
		fallback_material.albedo_color = Color(0.25, 0.29, 0.34)
		fallback.material_override = fallback_material
		car.add_child(fallback)
		push_warning("Garage preview asset missing: " + asset_path)
		return
	var model := packed.instantiate() as Node3D
	if model == null:
		push_warning("Garage preview asset could not be instantiated: " + asset_path)
		return
	model.name = "GaragePreviewModel"
	car.add_child(model)
	if not _fit_imported_car_model(model, car_length, car_width):
		model.queue_free()
		push_warning("Garage preview asset has no usable vehicle geometry: " + asset_path)
		return
	var stack: Array[Node] = [model]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is Node3D:
			(node as Node3D).visible = true
		if node is GeometryInstance3D:
			(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for child in node.get_children():
			stack.append(child)
	if profile_index == 0:
		_darken_bmw_wheels(model)
		_hide_bmw_wiper(model)
		_configure_bmw_glass(model)
		_add_bmw_interior(car, cabin_width, cabin_length)
	else:
		_configure_imported_car_glass(model)


func _darken_bmw_wheels(model_root: Node3D) -> int:
	var changed := 0
	var stack: Array[Node] = [model_root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child in node.get_children(): stack.append(child)
		if not (node is MeshInstance3D): continue
		var mesh_node := node as MeshInstance3D
		if mesh_node.mesh == null: continue
		var label := str(mesh_node.name).to_lower()
		var wheel_match := label.contains("wheel") or label.contains("rim") or label.contains("alloy") or label.contains("tire") or label.contains("tyre")
		for surface_index in range(mesh_node.mesh.get_surface_count()):
			var candidate_material := mesh_node.get_active_material(surface_index)
			if candidate_material != null:
				var material_label := candidate_material.resource_name.to_lower()
				wheel_match = wheel_match or material_label.contains("rim") or material_label.contains("wheel") or material_label.contains("tire") or material_label.contains("tyre")
		if not wheel_match: continue
		for surface_index in range(mesh_node.mesh.get_surface_count()):
			var source := mesh_node.get_active_material(surface_index)
			if source == null: continue
			var dark_mat := source.duplicate() as StandardMaterial3D
			if dark_mat == null:
				dark_mat = StandardMaterial3D.new()
			dark_mat.albedo_color = Color(0.025, 0.028, 0.032)
			dark_mat.metallic = 0.62
			dark_mat.roughness = 0.42
			mesh_node.set_surface_override_material(surface_index, dark_mat)
			changed += 1
	print("BMW wheel/rim dark surfaces configured: ", changed)
	return changed

func _hide_bmw_wiper(model_root: Node3D) -> int:
	# The green obstruction is a separate Blender mesh, not the glass.
	# Hide only the explicitly named wiper object; do not touch body panels.
	var hidden := 0
	var stack: Array[Node] = [model_root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child in node.get_children():
			stack.append(child)
		if node is MeshInstance3D and str(node.name).to_lower() == "wiper":
			(node as MeshInstance3D).visible = false
			hidden += 1
	print("BMW separate wiper obstruction hidden: ", hidden)
	return hidden


func _configure_bmw_glass(model_root: Node3D) -> int:
	# The actual windows use the transmission material "Two light gains darker".
	# "Glass.001" belongs to the front light lenses, so leave those untouched.
	var configured := 0
	var stack: Array[Node] = [model_root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child in node.get_children():
			stack.append(child)
		if not (node is MeshInstance3D):
			continue
		var mesh_node := node as MeshInstance3D
		if mesh_node.mesh == null:
			continue
		for surface_index in range(mesh_node.mesh.get_surface_count()):
			var source_material := mesh_node.get_active_material(surface_index)
			if source_material == null:
				continue
			var material_name := source_material.resource_name.to_lower()
			if not material_name.contains("two light gains darker") and not material_name.contains("window"):
				continue
			var glass := StandardMaterial3D.new()
			glass.resource_name = "DriveMaster transparent BMW windows"
			glass.albedo_color = Color(0.78, 0.89, 0.96, 0.12)
			glass.albedo_texture = null
			glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			glass.roughness = 0.08
			glass.metallic = 0.0
			glass.cull_mode = BaseMaterial3D.CULL_DISABLED
			glass.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			mesh_node.set_surface_override_material(surface_index, glass)
			print("BMW transparent window surface: ", mesh_node.name, " material=", material_name)
			configured += 1
	model_root.set_meta("transparent_glass_surfaces", configured)
	print("BMW actual window surfaces configured transparent: ", configured)
	return configured


func _add_bmw_interior(car: RigidBody3D, cabin_width: float, cabin_length: float) -> void:
	# Build the missing cockpit inside the existing fitted BMW. This is separate
	# from the hidden generic interior, so it remains visible through the glass.
	var interior := Node3D.new()
	interior.name = "BMWInterior"
	car.add_child(interior)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.025, 0.031, 0.039)
	dark.roughness = 0.78
	var leather := StandardMaterial3D.new()
	leather.albedo_color = Color(0.055, 0.061, 0.069)
	leather.roughness = 0.88
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color(0.12, 0.14, 0.16)
	trim.metallic = 0.48
	trim.roughness = 0.42

	var dashboard := MeshInstance3D.new()
	var dashboard_mesh := BoxMesh.new()
	dashboard_mesh.size = Vector3(cabin_width * 0.94, 0.17, 0.36)
	dashboard.mesh = dashboard_mesh
	dashboard.position = Vector3(0, 0.99, -cabin_length * 0.39)
	dashboard.material_override = dark
	interior.add_child(dashboard)


	for seat_x in [-cabin_width * 0.27, cabin_width * 0.27]:
		var seat_base := MeshInstance3D.new()
		var base_mesh := BoxMesh.new()
		base_mesh.size = Vector3(0.43, 0.18, 0.48)
		seat_base.mesh = base_mesh
		seat_base.position = Vector3(seat_x, 0.73, cabin_length * 0.18)
		seat_base.material_override = leather
		interior.add_child(seat_base)
		var seat_back := MeshInstance3D.new()
		var back_mesh := BoxMesh.new()
		back_mesh.size = Vector3(0.43, 0.56, 0.17)
		seat_back.mesh = back_mesh
		seat_back.position = Vector3(seat_x, 1.02, cabin_length * 0.34)
		seat_back.rotation.x = -0.10
		seat_back.material_override = leather
		interior.add_child(seat_back)
		var headrest := MeshInstance3D.new()
		var headrest_mesh := BoxMesh.new()
		headrest_mesh.size = Vector3(0.29, 0.19, 0.14)
		headrest.mesh = headrest_mesh
		headrest.position = Vector3(seat_x, 1.34, cabin_length * 0.35)
		headrest.material_override = leather
		interior.add_child(headrest)

	var steering_wheel := MeshInstance3D.new()
	var steering_ring := TorusMesh.new()
	steering_ring.inner_radius = 0.145
	steering_ring.outer_radius = 0.185
	steering_wheel.name = "SteeringWheel"
	steering_wheel.mesh = steering_ring
	steering_wheel.position = Vector3(-cabin_width * 0.25, 1.02, -cabin_length * 0.22)
	# TorusMesh is already in the vertical XY plane, facing the driver.
	steering_wheel.material_override = dark
	interior.add_child(steering_wheel)

	var steering_hub := MeshInstance3D.new()
	var hub_mesh := CylinderMesh.new()
	hub_mesh.top_radius = 0.055
	hub_mesh.bottom_radius = 0.055
	hub_mesh.height = 0.075
	steering_hub.name = "SteeringWheelHub"
	steering_hub.mesh = hub_mesh
	steering_hub.position = steering_wheel.position + Vector3(0, 0, -0.015)
	steering_hub.rotation_degrees.x = 90.0
	steering_hub.material_override = trim
	interior.add_child(steering_hub)
	for spoke_index in range(3):
		var spoke := MeshInstance3D.new()
		var spoke_mesh := BoxMesh.new()
		spoke_mesh.size = Vector3(0.035, 0.17, 0.035)
		spoke.mesh = spoke_mesh
		spoke.position = steering_wheel.position + Vector3(0, 0, -0.012)
		spoke.rotation.z = TAU * float(spoke_index) / 3.0
		spoke.material_override = trim
		interior.add_child(spoke)

	# Three metal pedals plus a separate clutch on the far left.
	for pedal_index in range(3):
		var pedal := MeshInstance3D.new()
		var pedal_mesh := BoxMesh.new()
		pedal_mesh.size = Vector3(0.105, 0.13, 0.045)
		pedal.mesh = pedal_mesh
		pedal.position = Vector3(-cabin_width * 0.25 + (pedal_index - 1) * 0.16, 0.59, 0.40)
		pedal.rotation.x = -0.22
		pedal.material_override = trim
		pedal.name = "ClutchPedal" if pedal_index == 0 else ("BrakePedal" if pedal_index == 1 else "ThrottlePedal")
		interior.add_child(pedal)
	car.set_meta("bmw_interior_added", true)

func _fit_imported_car_model(model_root: Node3D, target_length: float, target_width: float) -> bool:
	# Measure only vehicle-sized meshes. Some source scenes include a huge
	# ground plane (for example 200x200 units) which must never affect car fit.
	var bounds := AABB()
	var has_bounds := false
	var mesh_count := 0
	var skipped_oversized := 0
	var inverse_root := model_root.global_transform.affine_inverse()
	var max_vehicle_mesh_extent := maxf(target_length * 2.5, target_width * 6.0)
	var stack: Array[Node] = [model_root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child in node.get_children():
			stack.append(child)
		if node is MeshInstance3D and node.mesh != null:
			var mesh_node := node as MeshInstance3D
			var mesh_bounds := mesh_node.mesh.get_aabb()
			var to_root := inverse_root * mesh_node.global_transform
			var mesh_root_bounds := AABB()
			var has_mesh_bounds := false
			for x in [mesh_bounds.position.x, mesh_bounds.end.x]:
				for y in [mesh_bounds.position.y, mesh_bounds.end.y]:
					for z in [mesh_bounds.position.z, mesh_bounds.end.z]:
						var point := to_root * Vector3(x, y, z)
						if not has_mesh_bounds:
							mesh_root_bounds = AABB(point, Vector3.ZERO)
							has_mesh_bounds = true
						else:
							mesh_root_bounds = mesh_root_bounds.expand(point)
			if not has_mesh_bounds:
				continue
			var mesh_extent := maxf(mesh_root_bounds.size.x, maxf(mesh_root_bounds.size.y, mesh_root_bounds.size.z))
			if mesh_extent > max_vehicle_mesh_extent:
				skipped_oversized += 1
				print("Skipping oversized non-vehicle mesh: ", mesh_node.name, " bounds=", mesh_root_bounds.size)
				continue
			mesh_count += 1
			for x in [mesh_root_bounds.position.x, mesh_root_bounds.end.x]:
				for y in [mesh_root_bounds.position.y, mesh_root_bounds.end.y]:
					for z in [mesh_root_bounds.position.z, mesh_root_bounds.end.z]:
						var point := Vector3(x, y, z)
						if not has_bounds:
							bounds = AABB(point, Vector3.ZERO)
							has_bounds = true
						else:
							bounds = bounds.expand(point)
	if not has_bounds or bounds.size.length_squared() < 0.0001:
		push_warning("Custom BMW GLB contains no measurable vehicle-sized mesh geometry.")
		return false

	# Determine source axes from the filtered vehicle geometry, not scene props.
	var dimensions := [bounds.size.x, bounds.size.y, bounds.size.z]
	var length_axis := 0
	for axis_index in range(1, 3):
		if float(dimensions[axis_index]) > float(dimensions[length_axis]):
			length_axis = axis_index
	var height_axis := -1
	for axis_index in range(3):
		if axis_index == length_axis:
			continue
		if height_axis < 0 or float(dimensions[axis_index]) < float(dimensions[height_axis]):
			height_axis = axis_index
	var width_axis := 3 - length_axis - height_axis

	# Map the BMW's source front (+Z) to DriveMaster's forward (-Z), with
	# the shortest axis upright and the remaining axis across the car.
	var target_axes: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	target_axes[width_axis] = Vector3.RIGHT
	target_axes[height_axis] = Vector3.UP
	target_axes[length_axis] = Vector3(0.0, 0.0, -1.0)
	var alignment := Basis(target_axes[0], target_axes[1], target_axes[2])
	if alignment.determinant() < 0.0:
		target_axes[width_axis] = -target_axes[width_axis]
		alignment = Basis(target_axes[0], target_axes[1], target_axes[2])

	var aligned_bounds := AABB()
	var has_aligned_bounds := false
	for x in [bounds.position.x, bounds.end.x]:
		for y in [bounds.position.y, bounds.end.y]:
			for z in [bounds.position.z, bounds.end.z]:
				var point := alignment * Vector3(x, y, z)
				if not has_aligned_bounds:
					aligned_bounds = AABB(point, Vector3.ZERO)
					has_aligned_bounds = true
				else:
					aligned_bounds = aligned_bounds.expand(point)

	# Imported assets may use centimeters or a tiny scene-unit scale. Fit
	# them first, then validate the resulting vehicle dimensions in meters.
	var scale_factor := minf(target_length / maxf(aligned_bounds.size.z, 0.001), target_width / maxf(aligned_bounds.size.x, 0.001))
	var fitted_size := aligned_bounds.size * scale_factor
	var minimum_body_height := maxf(target_width * 0.20, target_length * 0.06)
	if mesh_count == 0 or fitted_size.x < 0.10 or fitted_size.z < 0.10 or fitted_size.y < minimum_body_height:
		push_warning("Custom vehicle geometry is too flat or incomplete after fitting. Bounds: %s fitted: %s" % [str(aligned_bounds.size), str(fitted_size)])
		return false

	var fitted_transform := model_root.transform
	fitted_transform.basis = alignment
	model_root.transform = fitted_transform
	model_root.scale = Vector3.ONE * scale_factor
	model_root.position = Vector3(
		-aligned_bounds.get_center().x * scale_factor,
		0.10 - aligned_bounds.position.y * scale_factor,
		-aligned_bounds.get_center().z * scale_factor
	)
	print("Custom BMW fit: meshes=", mesh_count, " skipped_oversized=", skipped_oversized, " source_bounds=", bounds.size, " aligned_bounds=", aligned_bounds.size, " axes(length/height/width)=", [length_axis, height_axis, width_axis], " scale=", scale_factor)
	return true


func _configure_imported_car_glass(model_root: Node3D) -> int:
	# The GT3 asset labels its window material GLASS. Only replace glass/window
	# surfaces; keep BODY, TIRE, WHEEL and cockpit materials/textures untouched.
	var configured := 0
	var stack: Array[Node] = [model_root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child in node.get_children():
			stack.append(child)
		if not (node is MeshInstance3D):
			continue
		var mesh_node := node as MeshInstance3D
		if mesh_node.mesh == null:
			continue
		for surface_index in range(mesh_node.mesh.get_surface_count()):
			var source_material := mesh_node.get_active_material(surface_index)
			if source_material == null:
				continue
			var material_name := source_material.resource_name.to_lower()
			var node_name := str(mesh_node.name).to_lower()
			if not (material_name.contains("glass") or material_name.contains("window") or node_name.contains("window") or node_name.contains("windshield")):
				continue
			var glass := StandardMaterial3D.new()
			glass.resource_name = "DriveMaster transparent GT3 glass"
			glass.albedo_color = Color(0.78, 0.89, 0.96, 0.20)
			glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			glass.roughness = 0.12
			glass.cull_mode = BaseMaterial3D.CULL_DISABLED
			glass.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			mesh_node.set_surface_override_material(surface_index, glass)
			configured += 1
	model_root.set_meta("transparent_glass_surfaces", configured)
	print("BMW M4 GT3 transparent glass surfaces configured: ", configured)
	return configured


func _create_body_shell(width: float, length: float) -> ArrayMesh:
	# Chunky cartoon body with a few broad flat sections and clean static geometry.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var longitudinal := 18
	# Each generated ring contains exactly eight vertices.
	var perimeter := 8
	var rings: Array[PackedVector3Array] = []
	for slice in range(longitudinal + 1):
		var t := float(slice) / float(longitudinal)
		var z := lerpf(-length * 0.5, length * 0.5, t)
		var half := width * 0.5 * (0.94 + 0.06 * sin(PI * t))
		rings.append(PackedVector3Array([
			Vector3(-half * 0.88, 0.43, z), Vector3(half * 0.88, 0.43, z),
			Vector3(half, 0.55, z), Vector3(half, 0.77, z),
			Vector3(half * 0.88, 0.86, z), Vector3(-half * 0.88, 0.86, z),
			Vector3(-half, 0.77, z), Vector3(-half, 0.55, z)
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
	part.set_meta("rest_position", at)
	part.set_meta("rest_scale", dimensions)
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

func _toggle_player_headlights() -> void:
	if not is_instance_valid(player):
		return
	headlights_enabled = not headlights_enabled
	var lamps: Variant = player.get_meta("headlight_nodes", [])
	if lamps is Array:
		for lamp in lamps:
			if is_instance_valid(lamp):
				lamp.visible = headlights_enabled
	if is_instance_valid(headlight_button):
		headlight_button.text = "LIGHTS  ·  ON" if headlights_enabled else "LIGHTS  ·  OFF"

func _animate_car_visuals(delta: float) -> void:
	var cars: Array[RigidBody3D] = []
	if is_instance_valid(player):
		cars.append(player)
	for rival in opponents:
		if is_instance_valid(rival):
			cars.append(rival)
	for car in cars:
		var forward := -car.global_transform.basis.z
		var speed := car.linear_velocity.dot(forward)
		var engine_audio := car.get_meta("engine_audio") as AudioStreamPlayer3D
		if is_instance_valid(engine_audio):
			engine_audio.pitch_scale = clampf(0.72 + absf(speed) / 42.0, 0.72, 1.85)
			engine_audio.volume_db = -27.0 + clampf(absf(speed) / 34.0, 0.0, 1.0) * 13.0
		var spin := float(car.get_meta("wheel_spin", 0.0)) + speed / 0.39 * delta
		car.set_meta("wheel_spin", spin)
		var wheel_pivots: Variant = car.get_meta("wheel_pivots", [])
		var wheel_spinners: Variant = car.get_meta("wheel_spinners", [])
		var steer_amount := 0.0
		if car == player:
			steer_amount = steer_axis
			if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
				steer_amount -= 1.0
			if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
				steer_amount += 1.0
		else:
			steer_amount = clampf(-car.angular_velocity.y * 0.18, -0.42, 0.42)
		steer_amount = clampf(steer_amount, -1.0, 1.0)
		for wheel_index in range(mini(wheel_pivots.size(), wheel_spinners.size())):
			var pivot := wheel_pivots[wheel_index] as Node3D
			var spinner := wheel_spinners[wheel_index] as Node3D
			if is_instance_valid(pivot) and is_instance_valid(spinner):
				pivot.rotation.y = steer_amount * 0.34 if pivot.position.z < 0.0 else 0.0
				spinner.rotation.x = spin
		var steering_visual := car.get_meta("steering_wheel_visual") as Node3D
		if is_instance_valid(steering_visual):
			steering_visual.rotation.z = -steer_amount * 0.58
		var pedals: Variant = car.get_meta("pedal_visuals", [])
		if pedals is Array and pedals.size() == 3:
			var throttle_active := touch_accel or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
			var brake_active := touch_reverse or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
			for pedal_index in range(3):
				var pedal := pedals[pedal_index] as Node3D
				if is_instance_valid(pedal):
					var pressed := throttle_active if pedal_index == 2 else (brake_active if pedal_index == 0 else false)
					pedal.rotation.x = move_toward(pedal.rotation.x, -0.48 if pressed else -0.22, delta * 4.0)

func _build_player() -> void:
	var profile: Dictionary = CAR_CATALOG[selected_car_index]
	var spawn_position := free_drive_spawn_position if current_mode == "FREE DRIVE" else Vector3(0, 1.5, 20)
	player = _make_car("Player", _get_car_paint(selected_car_index), spawn_position, true, selected_car_index)
	if current_mode == "FREE DRIVE":
		player.rotation.y = free_drive_spawn_yaw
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
	if not is_instance_valid(player):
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
	var desired_yaw_rate := -steer * travel_direction * handling * speed_factor
	player.angular_velocity.y = move_toward(player.angular_velocity.y, desired_yaw_rate, STEER_ACCEL * delta)
	var max_speed := float(player.get_meta("top_speed", MAX_SPEED))
	if speed > max_speed:
		player.linear_velocity -= forward * (speed - max_speed)
	if speed < -11.0:
		player.linear_velocity -= forward * (speed + 11.0)
	if player.global_position.y < -8:
		player.global_position = free_drive_spawn_position if current_mode == "FREE DRIVE" else Vector3(0, 2, 18)
		player.rotation.y = free_drive_spawn_yaw if current_mode == "FREE DRIVE" else 0.0
		player.linear_velocity = Vector3.ZERO
		player.angular_velocity = Vector3.ZERO

func _drive_ai(car: RigidBody3D, delta: float) -> void:
	if not is_instance_valid(player):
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
	var avoidance := _ai_raycast_avoidance(car)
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
	car.apply_central_force(-car.global_transform.basis.z * car.mass * float(car.get_meta("acceleration", 22.0)) * throttle)
	if speed > top_speed:
		car.linear_velocity = car.linear_velocity.normalized() * top_speed
	if car.global_position.y < -8:
		car.global_position = Vector3(randf_range(-18, 18), 2, randf_range(-18, 18))
		car.linear_velocity = Vector3.ZERO
		car.angular_velocity = Vector3.ZERO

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
	game_camera = Camera3D.new()
	game_camera.position = Vector3(0, 7, 12)
	game_camera.rotation_degrees = Vector3(-18, 0, 0)
	game_camera.current = true
	game_camera.fov = 72
	camera_rig.add_child(game_camera)

func _toggle_camera_view() -> void:
	_set_camera_view_mode((camera_view_mode + 1) % CAMERA_VIEW_NAMES.size())

func _set_camera_view_mode(mode: int) -> void:
	camera_view_mode = clampi(mode, 0, CAMERA_VIEW_NAMES.size() - 1)
	cockpit_view = camera_view_mode == 2
	if is_instance_valid(view_button):
		view_button.text = "VIEW  ·  " + str(CAMERA_VIEW_NAMES[camera_view_mode])
	for i in range(camera_mode_buttons.size()):
		var mode_button := camera_mode_buttons[i]
		if is_instance_valid(mode_button):
			mode_button.set_pressed_no_signal(i == camera_view_mode)
	if is_instance_valid(cockpit_height_panel):
		cockpit_height_panel.visible = true

func _set_cockpit_camera_height(value: float) -> void:
	cockpit_camera_height = clampf(value, 0.28, 0.58)
	if is_instance_valid(cockpit_height_slider) and not is_equal_approx(cockpit_height_slider.value, cockpit_camera_height):
		cockpit_height_slider.set_value_no_signal(cockpit_camera_height)
	if is_instance_valid(cockpit_height_label):
		cockpit_height_label.text = "COCKPIT HEIGHT  ·  %.2f" % cockpit_camera_height

func _adjust_cockpit_camera_height(amount: float) -> void:
	_set_cockpit_camera_height(cockpit_camera_height + amount)

func _update_camera(delta: float) -> void:
	if camera_view_mode == 2:
		camera_rig.global_position = player.global_position
		camera_rig.global_rotation = player.global_rotation
		# Driver-eye view, positioned just behind the steering wheel.
		game_camera.position = Vector3(-0.17 * VEHICLE_VISUAL_SCALE, cockpit_camera_height, 0.045 * VEHICLE_VISUAL_SCALE)
		game_camera.rotation_degrees = Vector3(-2.0, camera_orbit_yaw, 0)
		game_camera.fov = 82
	elif camera_view_mode == 1:
		camera_rig.global_position = player.global_position
		camera_rig.global_rotation = player.global_rotation
		# Hood view: low and forward, with the road visible over the bonnet.
		game_camera.position = Vector3(0.0, cockpit_camera_height, -0.48)
		game_camera.rotation_degrees = Vector3(-4.0, camera_orbit_yaw, 0)
		game_camera.fov = 78
	else:
		var yaw_radians := deg_to_rad(camera_orbit_yaw)
		var pitch_radians := deg_to_rad(camera_orbit_pitch)
		var distance := 11.5
		var horizontal := cos(pitch_radians) * distance
		var offset := Vector3(sin(yaw_radians) * horizontal, sin(pitch_radians) * distance + 1.8, cos(yaw_radians) * horizontal)
		var desired := player.global_position + offset
		camera_rig.global_position = camera_rig.global_position.lerp(desired, 1.0 - exp(-5.0 * delta))
		camera_rig.look_at(player.global_position + Vector3(0, 0.85, 0), Vector3.UP)
		game_camera.position = Vector3.ZERO
		game_camera.fov = 72

func _count_live_opponents() -> int:
	var active := 0
	for rival in opponents:
		if is_instance_valid(rival):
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
	panel.color = Color(0.012, 0.022, 0.028, 0.88)
	panel.position = Vector2(18, 18)
	panel.size = Vector2(310, 126)
	layer.add_child(panel)
	var accent := ColorRect.new()
	accent.color = Color(0.25, 0.82, 0.56)
	accent.position = Vector2(18, 18)
	accent.size = Vector2(5, 126)
	layer.add_child(accent)

	hud = Label.new()
	hud.position = Vector2(32, 22)
	hud.add_theme_font_size_override("font_size", 22)
	hud.text = current_mode
	layer.add_child(hud)
	speed_label = Label.new()
	speed_label.position = Vector2(32, 53)
	speed_label.add_theme_font_size_override("font_size", 20)
	layer.add_child(speed_label)
	count_label = Label.new()
	count_label.position = Vector2(32, 81)
	count_label.add_theme_font_size_override("font_size", 16)
	layer.add_child(count_label)
	if current_mode == "FREE DRIVE":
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
	var reverse_pedal := _add_pedal(layer, "REVERSE", "▼", Vector2(880, 555), Vector2(150, 135))
	reverse_pedal.button_down.connect(_set_touch_reverse.bind(true))
	reverse_pedal.button_up.connect(_set_touch_reverse.bind(false))
	var accelerate_pedal := _add_pedal(layer, "ACCELERATE", "▲", Vector2(1055, 535), Vector2(170, 155))
	accelerate_pedal.button_down.connect(_set_touch_accelerate.bind(true))
	accelerate_pedal.button_up.connect(_set_touch_accelerate.bind(false))
	headlight_button = Button.new()
	headlight_button.text = "LIGHTS  ·  ON" if headlights_enabled else "LIGHTS  ·  OFF"
	headlight_button.position = Vector2(325, 22)
	headlight_button.size = Vector2(150, 44)
	headlight_button.pressed.connect(_toggle_player_headlights)
	layer.add_child(headlight_button)
	view_button = Button.new()
	view_button.text = "VIEW  ·  CHASE"
	view_button.position = Vector2(490, 22)
	view_button.size = Vector2(175, 44)
	view_button.pressed.connect(_toggle_camera_view)
	layer.add_child(view_button)
	camera_mode_buttons.clear()
	cockpit_height_panel = PanelContainer.new()
	cockpit_height_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	cockpit_height_panel.offset_left = -430.0
	cockpit_height_panel.offset_top = 68.0
	cockpit_height_panel.offset_right = -16.0
	cockpit_height_panel.offset_bottom = 270.0
	cockpit_height_panel.visible = true
	layer.add_child(cockpit_height_panel)
	var camera_settings_column := VBoxContainer.new()
	camera_settings_column.add_theme_constant_override("separation", 7)
	cockpit_height_panel.add_child(camera_settings_column)
	var camera_title := Label.new()
	camera_title.text = "CAMERA VIEW"
	camera_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	camera_title.add_theme_font_size_override("font_size", 18)
	camera_settings_column.add_child(camera_title)
	var camera_mode_row := HBoxContainer.new()
	camera_mode_row.add_theme_constant_override("separation", 6)
	camera_settings_column.add_child(camera_mode_row)
	for mode_index in range(CAMERA_VIEW_NAMES.size()):
		var mode_button := Button.new()
		mode_button.text = str(CAMERA_VIEW_NAMES[mode_index])
		mode_button.toggle_mode = true
		mode_button.custom_minimum_size = Vector2(116, 44)
		mode_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mode_button.pressed.connect(_set_camera_view_mode.bind(mode_index))
		camera_mode_buttons.append(mode_button)
		camera_mode_row.add_child(mode_button)
	cockpit_height_label = Label.new()
	cockpit_height_label.text = "CAMERA HEIGHT  ·  %.2f" % cockpit_camera_height
	cockpit_height_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cockpit_height_label.add_theme_font_size_override("font_size", 16)
	camera_settings_column.add_child(cockpit_height_label)
	var camera_height_row := HBoxContainer.new()
	camera_height_row.add_theme_constant_override("separation", 7)
	camera_settings_column.add_child(camera_height_row)
	var camera_lower_button := Button.new()
	camera_lower_button.text = "−"
	camera_lower_button.custom_minimum_size = Vector2(48, 46)
	camera_lower_button.add_theme_font_size_override("font_size", 27)
	camera_lower_button.pressed.connect(_adjust_cockpit_camera_height.bind(-0.025))
	camera_height_row.add_child(camera_lower_button)
	cockpit_height_slider = HSlider.new()
	cockpit_height_slider.custom_minimum_size = Vector2(180, 46)
	cockpit_height_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cockpit_height_slider.min_value = 0.28
	cockpit_height_slider.max_value = 0.58
	cockpit_height_slider.step = 0.01
	cockpit_height_slider.value = cockpit_camera_height
	cockpit_height_slider.value_changed.connect(_set_cockpit_camera_height)
	camera_height_row.add_child(cockpit_height_slider)
	var camera_raise_button := Button.new()
	camera_raise_button.text = "+"
	camera_raise_button.custom_minimum_size = Vector2(48, 46)
	camera_raise_button.add_theme_font_size_override("font_size", 27)
	camera_raise_button.pressed.connect(_adjust_cockpit_camera_height.bind(0.025))
	camera_height_row.add_child(camera_raise_button)
	_set_camera_view_mode(camera_view_mode)
	_apply_ui_theme(layer)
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

func _add_pedal(parent: CanvasLayer, caption: String, arrow: String, pos: Vector2, dimensions: Vector2) -> Button:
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
	return pedal

func _update_hud() -> void:
	var speed := int(absf(player.linear_velocity.dot(-player.global_transform.basis.z)) * 3.6)
	speed_label.text = "SPEED   %d km/h" % speed
	if current_mode == "RACE":
		count_label.text = "LAP   %d / %d   CHECKPOINT %d/%d" % [race_lap, race_total_laps, race_checkpoint + 1, race_points.size()]
	else:
		count_label.text = "ELIMINATED   %d / %d" % [derby_total_opponents - _count_live_opponents(), derby_total_opponents]
		_update_opponent_counter()
	hud.text = current_mode

func _make_simple_material(color: Color, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = 0.48
	return material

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
	part.set_meta("deformable", true)
	part.set_meta("rest_position", at)
	part.set_meta("rest_scale", part.scale)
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
	_apply_ui_theme(overlay)

func _restart_current_mode() -> void:
	var mode := current_mode
	_start_game(mode)

func _on_car_collision(other: Node, car: RigidBody3D) -> void:
	if not is_instance_valid(other) or not is_instance_valid(car):
		return
	var relative_velocity := car.linear_velocity
	if other is RigidBody3D and other != car:
		relative_velocity -= (other as RigidBody3D).linear_velocity
	var impact_speed := relative_velocity.length()
	if impact_speed < 1.0:
		return
	_play_crash_sound(car, impact_speed)
	var contact_point := (car.global_position + other.global_position) * 0.5
	var contact_normal := relative_velocity.normalized()
	if is_instance_valid(crash_engine_bridge):
		crash_engine_bridge.submit_contact(
			car.get_instance_id(),
			other.get_instance_id(),
			contact_point,
			contact_normal,
			relative_velocity,
			elapsed
		)
extends Node3D

const ARENA_SIZE := 74.0
const VEHICLE_VISUAL_SCALE := 1.0
const CITY_ENVIRONMENT_SCALE := 1.0
const CAMERA_VIEW_NAMES := ["CHASE", "HOOD", "COCKPIT"]
const BACKGROUND_MUSIC_TRACKS: Array[AudioStream] = [preload("res://assets/music/the_weight_of_granite.mp3")]
const MAX_SPEED := 34.0
const ACCELERATION := 25.0
const STEER_RATE := 2.85
const STEER_ACCEL := 11.5
const AI_STEER_RATE := 2.05
const AI_STEER_ACCEL := 8.5
const CAR_CATALOG = [
	{"name":"BMW M4 (CUSTOM)","price":45000,"tier":"SPECIAL / CUSTOM","class":"CUSTOM BMW COUPE","paint":Color(0.12,0.16,0.22),"width":1.98,"length":4.78,"cabin_width":1.50,"cabin_length":1.62,"cabin_height":0.52,"max_speed":42.0,"acceleration":29.0,"handling":2.85,"mass":1580.0},
	{"name":"BMW M4 GT3","price":85000,"tier":"GT3 / TRACK","class":"BMW M4 GT3 RACE CAR","paint":Color(0.82,0.84,0.88),"width":2.04,"length":4.92,"cabin_width":1.52,"cabin_length":1.72,"cabin_height":0.50,"max_speed":49.0,"acceleration":33.0,"handling":3.35,"mass":1250.0},
	{"name":"2009 SSC ULTIMATE AERO TT","price":120000,"tier":"HYPERCAR / 2009","class":"SSC ULTIMATE AERO HYPERCAR","paint":Color(0.66,0.69,0.73),"width":1.99,"length":4.47,"cabin_width":1.50,"cabin_length":1.68,"cabin_height":0.48,"max_speed":56.0,"acceleration":36.0,"handling":3.25,"mass":1247.0}
]

var player: RigidBody3D
var crash_engine_bridge: DriveMasterCrashEngineBridge
var opponents: Array[RigidBody3D] = []
var touch_points: Dictionary = {}
var touch_accel := false
var touch_reverse := false
var steer_axis := 0.0
var hits := 0
var elapsed := 0.0
var hud: Label
var speed_label: Label
var headlight_button: Button
var count_label: Label
var camera_rig: Node3D
var game_camera: Camera3D
var cockpit_view := false
var camera_view_mode := 0
var camera_mode_buttons: Array[Button] = []
var cockpit_camera_height := 0.43
var cockpit_height_slider: HSlider
var cockpit_height_label: Label
var cockpit_height_panel: PanelContainer
var free_drive_spawn_position := Vector3(0, 1.5, 20)
var free_drive_spawn_yaw := 0.0
var camera_orbit_yaw := 0.0
var camera_orbit_pitch := 24.0
var view_button: Button
var music_player: AudioStreamPlayer
var crash_player: AudioStreamPlayer3D
var engine_stream: AudioStreamWAV
var music_tracks: Array[AudioStream] = []
var music_track_order: Array[int] = []
var music_track_cursor := 0
var crash_stream: AudioStreamWAV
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
var garage_preview_container: SubViewportContainer
var city_tiles: Array[Node3D] = []
var city_tile_centers: Array[Vector3] = []
var city_collision_shapes: Array[CollisionShape3D] = []
var active_city_collision_index := -1
var city_tile_visibility_radius := INF
var city_mesh_visibility_distance := 0.0
var game_result_shown := false
var derby_round_active := false
var developer_ai_enabled := true
var game_ui_layer: CanvasLayer
var wallet := 0
var owned_cars: Array = [0]
var car_upgrades: Dictionary = {}
var car_paints: Dictionary = {}
var car_rims: Dictionary = {}
var car_kits: Dictionary = {}
var garage_car_index := 0
var opponent_corner_label: Label
var derby_total_opponents := 0
var reward_paid_this_event := false
var _dynamic_lights: Array[OmniLight3D] = []
var _mobile_light_update_timer := 0.0
var headlights_enabled := false
var developer_mode_enabled := false
var developer_lab_root: Control
var vr_preview_root: Control
var vr_preview_active := false
var vr_preview_profile := "QUEST 3S"
var vr_preview_profile_label: Label
var vr_preview_cameras: Array[Camera3D] = []
var vr_preview_stats_label: Label
var vr_preview_stats_timer := 0.0
var vr_preview_yaw := 0.0
var vr_preview_pitch := 0.0
var vr_preview_settings := {
	"head_look": true,
	"floating_hud": true,
	"comfort_vignette": false,
	"controller_markers": true,
	"controller_pointer": false,
	"debug_stats": true
}

const PAINT_NAMES := ["ARCTIC", "RACING RED", "ELECTRIC BLUE", "LIME", "SUNSET ORANGE", "VIOLET", "GRAPHITE", "GOLD", "PEARL"]
const PAINT_COLORS := [Color(0.88,0.91,0.94), Color(0.78,0.055,0.035), Color(0.035,0.27,0.88), Color(0.22,0.78,0.16), Color(0.96,0.27,0.035), Color(0.40,0.12,0.72), Color(0.10,0.12,0.15), Color(0.82,0.60,0.08), Color(0.60,0.74,0.76)]
const RIM_NAMES := ["SILVER", "BLACK", "GOLD", "BRONZE", "WHITE", "GUNMETAL"]
const RIM_COLORS := [Color(0.72,0.77,0.82), Color(0.035,0.04,0.05), Color(0.82,0.58,0.12), Color(0.42,0.22,0.11), Color(0.92,0.93,0.94), Color(0.22,0.27,0.32)]
const BODY_KIT_NAMES := ["STOCK", "TRACK", "ARMORED"]

func _ready() -> void:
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
		get_viewport().scaling_3d_scale = 0.8
	_load_progress()
	_build_intro()
	_setup_audio()
	crash_engine_bridge = DriveMasterCrashEngineBridge.new()
	crash_engine_bridge.initialize()

func _process(delta: float) -> void:
	if not game_started and is_instance_valid(preview_car):
		preview_car.rotation.y += delta * (0.16 if OS.has_feature("mobile") else 0.28)
	if vr_preview_active and bool(vr_preview_settings.get("debug_stats", true)) and is_instance_valid(vr_preview_stats_label):
		vr_preview_stats_timer -= delta
		if vr_preview_stats_timer <= 0.0:
			vr_preview_stats_timer = 0.35
			vr_preview_stats_label.text = "LOCAL PREVIEW  ·  %d FPS" % Engine.get_frames_per_second()
	if game_started:
		_animate_car_visuals(delta)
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
	# Drag directly on the garage preview to inspect the vehicle.
	if not game_started and is_instance_valid(preview_car) and is_instance_valid(garage_preview_container):
		var preview_rect := garage_preview_container.get_global_rect()
		if event is InputEventScreenDrag and preview_rect.has_point(event.position):
			preview_car.rotation.y -= event.relative.x * 0.010
			return
		if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and preview_rect.has_point(event.position):
			preview_car.rotation.y -= event.relative.x * 0.010
			return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_L and game_started:
		_toggle_player_headlights()
	if vr_preview_active:
		if event is InputEventScreenDrag and bool(vr_preview_settings.get("head_look", true)):
			vr_preview_yaw = clampf(vr_preview_yaw - event.relative.x * 0.12, -65.0, 65.0)
			vr_preview_pitch = clampf(vr_preview_pitch - event.relative.y * 0.10, -28.0, 28.0)
			_apply_vr_preview_camera_rotation()
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			touch_points[event.index] = event.position
		else:
			touch_points.erase(event.index)
		_update_touch_controls()
	elif event is InputEventScreenDrag:
		var dragging_camera_ui := false
		if is_instance_valid(cockpit_height_panel):
			dragging_camera_ui = cockpit_height_panel.get_global_rect().has_point(event.position)
		if is_instance_valid(view_button) and view_button.get_global_rect().has_point(event.position):
			dragging_camera_ui = true
		if game_started and not dragging_camera_ui and event.position.y < get_viewport().get_visible_rect().size.y * 0.68:
			camera_orbit_yaw = wrapf(camera_orbit_yaw - event.relative.x * 0.22, -180.0, 180.0)
			camera_orbit_pitch = clampf(camera_orbit_pitch - event.relative.y * 0.16, 8.0, 58.0)
		touch_points[event.index] = event.position
		_update_touch_controls()

func _update_touch_controls() -> void:
	var size := get_viewport().get_visible_rect().size
	var left_pressed := false
	var right_pressed := false
	for point in touch_points.values():
		var p: Vector2 = point
		if p.y >= size.y * 0.62:
			var x_ratio := p.x / maxf(size.x, 1.0)
			# Steering pads remain coordinate-based. Pedals use their own
			# Button down/up signals so reverse and accelerate cannot swap.
			if x_ratio < 0.125:
				left_pressed = true
			elif x_ratio < 0.24:
				right_pressed = true
	steer_axis = float(right_pressed) - float(left_pressed)


func _set_touch_reverse(pressed: bool) -> void:
	touch_reverse = pressed


func _set_touch_accelerate(pressed: bool) -> void:
	touch_accel = pressed


func _setup_audio() -> void:
	if not is_instance_valid(music_player):
		music_player = AudioStreamPlayer.new()
		music_player.name = "BackgroundMusic"
		music_player.volume_db = -8.0
		music_player.bus = "Master"
		music_player.process_mode = Node.PROCESS_MODE_ALWAYS
		music_player.finished.connect(_play_next_music_track)
		add_child(music_player)
		_load_music_playlist()
		_play_next_music_track()
	if not is_instance_valid(crash_player):
		crash_stream = _make_crash_sound()
		crash_player = AudioStreamPlayer3D.new()
		crash_player.name = "CrashAudio"
		crash_player.stream = crash_stream
		crash_player.volume_db = -5.0
		crash_player.max_distance = 90.0
		add_child(crash_player)
	engine_stream = _make_engine_loop()

func _load_music_playlist() -> void:
	music_tracks.clear()
	music_track_order.clear()
	music_track_cursor = 0
	# Preloaded resources are included in the exported Android PCK at build time.
	for track in BACKGROUND_MUSIC_TRACKS:
		if track != null:
			music_tracks.append(track)
	if music_tracks.is_empty():
		push_warning("No background music tracks were preloaded.")
		return
	music_track_order.resize(music_tracks.size())
	for i in range(music_tracks.size()):
		music_track_order[i] = i
	music_track_order.shuffle()

func _play_next_music_track() -> void:
	if not is_instance_valid(music_player) or music_tracks.is_empty():
		return
	if music_track_cursor >= music_track_order.size():
		music_track_order.shuffle()
		music_track_cursor = 0
		if music_track_order.size() > 1 and music_track_order[0] == music_player.get_meta("last_track_index", -1):
			music_track_order.reverse()
	var track_index: int = music_track_order[music_track_cursor]
	music_track_cursor += 1
	music_player.set_meta("last_track_index", track_index)
	music_player.stream = music_tracks[track_index]
	music_player.play()

func _make_wav(samples: PackedByteArray, frames: int, looped: bool) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	stream.stereo = false
	stream.data = samples
	if looped:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = frames
	return stream

func _make_piano_loop() -> AudioStreamWAV:
	var rate := 22050
	var frames := rate * 6
	var samples := PackedByteArray()
	samples.resize(frames * 2)
	var notes := [261.63, 329.63, 392.00, 523.25, 392.00, 329.63, 293.66, 349.23]
	for i in range(frames):
		var time := float(i) / float(rate)
		var note_index := int(time / 0.75) % notes.size()
		var local_time := fmod(time, 0.75)
		var frequency: float = notes[note_index]
		var envelope := exp(-local_time * 2.4)
		var fundamental := sin(TAU * frequency * local_time)
		var second := sin(TAU * frequency * 2.0 * local_time) * 0.32
		var third := sin(TAU * frequency * 3.0 * local_time) * 0.12
		var lower := sin(TAU * (frequency * 0.5) * time) * 0.10
		var value := (fundamental + second + third) * envelope * 0.19 + lower * 0.12
		samples.encode_s16(i * 2, int(clampf(value, -0.98, 0.98) * 32767.0))
	return _make_wav(samples, frames, true)

func _make_engine_loop() -> AudioStreamWAV:
	var rate := 22050
	var frames := rate
	var samples := PackedByteArray()
	samples.resize(frames * 2)
	for i in range(frames):
		var time := float(i) / float(rate)
		var value := sin(TAU * 58.0 * time) * 0.42 + sin(TAU * 116.0 * time) * 0.22 + sin(TAU * 174.0 * time) * 0.10
		value += sin(TAU * 29.0 * time) * 0.18
		samples.encode_s16(i * 2, int(clampf(value * 0.42, -0.9, 0.9) * 32767.0))
	return _make_wav(samples, frames, true)

func _make_crash_sound() -> AudioStreamWAV:
	var rate := 22050
	var frames := int(rate * 0.52)
	var samples := PackedByteArray()
	samples.resize(frames * 2)
	for i in range(frames):
		var time := float(i) / float(rate)
		var envelope := exp(-time * 8.0)
		var noise := sin(float(i) * 12.9898) * sin(float(i) * 78.233)
		var metal := sin(TAU * (92.0 + time * 120.0) * time) * 0.35
		var value := (noise * 0.72 + metal) * envelope * 0.62
		samples.encode_s16(i * 2, int(clampf(value, -0.98, 0.98) * 32767.0))
	return _make_wav(samples, frames, false)

func _play_crash_sound(car: RigidBody3D, impact_speed: float) -> void:
	if not is_instance_valid(crash_player) or impact_speed < 6.0:
		return
	crash_player.global_position = car.global_position
	crash_player.pitch_scale = randf_range(0.88, 1.12)
	crash_player.volume_db = clampf(-8.0 + impact_speed * 0.12, -8.0, 0.0)
	crash_player.play()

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
	logo.text = "DRIVEMASTER"
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.add_theme_font_size_override("font_size", 42)
	logo.add_theme_color_override("font_color", Color(0.94, 0.94, 0.94))
	center.add_child(logo)

	var intro := Label.new()
	intro.text = "A super-realistic derby game. Beautiful scenery, lots of cars, races and derbies. A free-drive mode where you can explore beautiful cities and landscapes while still being able to collide. Real-time vehicle collisions.\n\nCars must be unlocked with event winnings. Win races and derbies to earn money, then spend it upgrading your cars.\n\nDrive against intelligent AI when you want company, or race and play with friends in online multiplayer. Chat with other players in-game and play together across Windows, Android and Linux. Multiplayer requires an internet connection. macOS is not supported."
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
	_apply_ui_theme(root)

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
	title.text = "DRIVEMASTER"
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

	var developer_toggle := Button.new()
	developer_toggle.text = "DEVELOPER MODE  ·  %s" % ("ON" if developer_mode_enabled else "OFF")
	developer_toggle.position = Vector2(920, 570)
	developer_toggle.size = Vector2(290, 50)
	developer_toggle.add_theme_font_size_override("font_size", 17)
	developer_toggle.pressed.connect(_toggle_developer_mode)
	root.add_child(developer_toggle)
	if developer_mode_enabled:
		var developer_lab_button := Button.new()
		developer_lab_button.text = "OPEN DEVELOPER LAB"
		developer_lab_button.position = Vector2(920, 630)
		developer_lab_button.size = Vector2(290, 48)
		developer_lab_button.add_theme_font_size_override("font_size", 17)
		developer_lab_button.pressed.connect(_build_developer_lab)
		root.add_child(developer_lab_button)

	var footer := Label.new()
	footer.text = "ANDROID BUILD  •  EARLY PROTOTYPE"
	footer.position = Vector2(75, 650)
	footer.add_theme_font_size_override("font_size", 14)
	footer.add_theme_color_override("font_color", Color(0.42, 0.45, 0.49))
	root.add_child(footer)
	var hero_panel := Panel.new()
	hero_panel.position = Vector2(540, 175)
	hero_panel.size = Vector2(650, 365)
	var hero_style := StyleBoxFlat.new()
	hero_style.bg_color = Color(0.035, 0.052, 0.060, 0.96)
	hero_style.border_color = Color(0.12, 0.28, 0.24, 1.0)
	hero_style.set_border_width_all(2)
	hero_style.set_corner_radius_all(18)
	hero_panel.add_theme_stylebox_override("panel", hero_style)
	root.add_child(hero_panel)
	var hero_title := Label.new()
	hero_title.text = "BUILT TO DRIVE.\nMADE TO BREAK."
	hero_title.position = Vector2(42, 48)
	hero_title.size = Vector2(560, 150)
	hero_title.add_theme_font_size_override("font_size", 42)
	hero_title.add_theme_color_override("font_color", Color(0.93, 0.97, 0.95))
	hero_panel.add_child(hero_title)
	var hero_copy := Label.new()
	hero_copy.text = "OPEN CITY  /  STREET RACING  /  DESTRUCTION"
	hero_copy.position = Vector2(44, 220)
	hero_copy.size = Vector2(550, 40)
	hero_copy.add_theme_font_size_override("font_size", 17)
	hero_copy.add_theme_color_override("font_color", Color(0.42, 0.82, 0.65))
	hero_panel.add_child(hero_copy)
	var hero_note := Label.new()
	hero_note.text = "Choose a mode to enter the world.\nYour garage and progress are saved locally."
	hero_note.position = Vector2(44, 280)
	hero_note.size = Vector2(540, 75)
	hero_note.add_theme_font_size_override("font_size", 18)
	hero_note.add_theme_color_override("font_color", Color(0.68, 0.74, 0.76))
	hero_panel.add_child(hero_note)
	_apply_ui_theme(root)

func _apply_ui_theme(root: Node) -> void:
	for node in root.find_children("*", "Button", true, false):
		var button := node as Button
		var normal := StyleBoxFlat.new()
		normal.bg_color = Color(0.055, 0.075, 0.082, 1.0)
		normal.border_color = Color(0.17, 0.27, 0.26, 1.0)
		normal.set_border_width_all(1)
		normal.set_corner_radius_all(10)
		normal.content_margin_left = 14.0
		normal.content_margin_right = 14.0
		var hover := normal.duplicate() as StyleBoxFlat
		hover.bg_color = Color(0.10, 0.16, 0.15, 1.0)
		hover.border_color = Color(0.28, 0.82, 0.57, 1.0)
		var pressed := normal.duplicate() as StyleBoxFlat
		pressed.bg_color = Color(0.12, 0.24, 0.20, 1.0)
		button.add_theme_stylebox_override("normal", normal)
		button.add_theme_stylebox_override("hover", hover)
		button.add_theme_stylebox_override("pressed", pressed)
		button.add_theme_color_override("font_color", Color(0.91, 0.96, 0.94))
		button.add_theme_color_override("font_hover_color", Color(0.40, 0.94, 0.68))
		button.add_theme_font_size_override("font_size", 17)

func _add_menu_button(parent: VBoxContainer, caption: String, action: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(390, 58)
	button.add_theme_font_size_override("font_size", 19)
	button.pressed.connect(action)
	parent.add_child(button)


func _toggle_developer_mode() -> void:
	developer_mode_enabled = not developer_mode_enabled
	_save_progress()
	vr_preview_active = false
	vr_preview_cameras.clear()
	vr_preview_stats_label = null
	developer_lab_root = null
	vr_preview_root = null
	for child in screen_layer.get_children():
		child.queue_free()
	_build_main_menu()

func _build_developer_lab() -> void:
	if not developer_mode_enabled:
		return
	var root := Control.new()
	root.name = "DeveloperLab"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	screen_layer.add_child(root)
	developer_lab_root = root
	var background := ColorRect.new()
	background.color = Color(0.012, 0.016, 0.022, 0.985)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(background)
	var panel := Panel.new()
	panel.position = Vector2(40, 34)
	panel.size = Vector2(1200, 652)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.044, 0.055, 0.98)
	style.border_color = Color(0.18, 0.25, 0.32, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(18)
	panel.add_theme_stylebox_override("panel", style)
	root.add_child(panel)
	var title := Label.new()
	title.text = "DRIVEMASTER  /  DEVELOPER TOOLS"
	title.position = Vector2(32, 22)
	title.size = Vector2(760, 46)
	title.add_theme_font_size_override("font_size", 31)
	title.add_theme_color_override("font_color", Color(0.94, 0.96, 0.99))
	panel.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "TEST CONTROLS  ·  SANDBOX UTILITIES  ·  LIVE SESSION DEBUG"
	subtitle.position = Vector2(35, 67)
	subtitle.size = Vector2(820, 28)
	subtitle.add_theme_font_size_override("font_size", 15)
	subtitle.add_theme_color_override("font_color", Color(0.52, 0.64, 0.73))
	panel.add_child(subtitle)
	var disable_button := Button.new()
	disable_button.text = "DEVELOPER MODE: ON"
	disable_button.position = Vector2(820, 28)
	disable_button.size = Vector2(205, 46)
	disable_button.pressed.connect(_toggle_developer_mode)
	panel.add_child(disable_button)
	var back_button := Button.new()
	back_button.text = "BACK"
	back_button.position = Vector2(1040, 28)
	back_button.size = Vector2(125, 46)
	back_button.pressed.connect(_close_developer_lab)
	panel.add_child(back_button)
	var gameplay_heading := Label.new()
	gameplay_heading.text = "GAMEPLAY TESTING"
	gameplay_heading.position = Vector2(36, 124)
	gameplay_heading.size = Vector2(500, 32)
	gameplay_heading.add_theme_font_size_override("font_size", 21)
	gameplay_heading.add_theme_color_override("font_color", Color(0.88, 0.92, 0.96))
	panel.add_child(gameplay_heading)
	_dev_add_button(panel, "SPAWN TEST OPPONENT", Vector2(38, 174), _dev_spawn_opponent)
	_dev_add_button(panel, "ADD $10,000", Vector2(38, 366), _dev_add_cash)
	var ai_button := Button.new()
	ai_button.text = "AI DRIVING  ·  %s" % ("ON" if developer_ai_enabled else "OFF")
	ai_button.position = Vector2(38, 430)
	ai_button.size = Vector2(490, 52)
	ai_button.pressed.connect(func():
		developer_ai_enabled = not developer_ai_enabled
		ai_button.text = "AI DRIVING  ·  %s" % ("ON" if developer_ai_enabled else "OFF")
	)
	panel.add_child(ai_button)
	var debug_heading := Label.new()
	debug_heading.text = "LIVE DIAGNOSTICS"
	debug_heading.position = Vector2(590, 124)
	debug_heading.size = Vector2(500, 32)
	debug_heading.add_theme_font_size_override("font_size", 21)
	debug_heading.add_theme_color_override("font_color", Color(0.88, 0.92, 0.96))
	panel.add_child(debug_heading)
	var diagnostics := Label.new()
	diagnostics.position = Vector2(592, 174)
	diagnostics.size = Vector2(520, 250)
	diagnostics.add_theme_font_size_override("font_size", 18)
	diagnostics.add_theme_color_override("font_color", Color(0.68, 0.78, 0.84))
	diagnostics.text = "ENGINE  ·  GODOT %s\nRENDERER  ·  %s\nDISPLAY  ·  %s\nFPS  ·  %d\nCARS IN SESSION  ·  %d\nMODE  ·  %s" % [Engine.get_version_info().string, RenderingServer.get_video_adapter_name(), str(DisplayServer.window_get_size()), Engine.get_frames_per_second(), opponents.size() + (1 if is_instance_valid(player) else 0), current_mode]
	panel.add_child(diagnostics)
	var note := Label.new()
	note.text = "Tools are local testing utilities. Spawn and repair controls require an active gameplay session."
	note.position = Vector2(592, 448)
	note.size = Vector2(520, 72)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 15)
	note.add_theme_color_override("font_color", Color(0.56, 0.64, 0.72))
	panel.add_child(note)
	_apply_ui_theme(root)

func _dev_add_button(parent: Control, caption: String, at: Vector2, action: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.position = at
	button.size = Vector2(490, 52)
	button.add_theme_font_size_override("font_size", 17)
	button.pressed.connect(action)
	parent.add_child(button)

func _dev_spawn_opponent() -> void:
	if not is_instance_valid(player):
		return
	var index := (selected_car_index + opponents.size() + 1) % CAR_CATALOG.size()
	var profile: Dictionary = CAR_CATALOG[index]
	var spawn := player.global_position + player.global_transform.basis.x * 7.0 + player.global_transform.basis.z * 9.0
	spawn.y = 1.5
	var rival := _make_car("Dev_Rival_%d" % opponents.size(), profile["paint"], spawn, false, index)
	rival.set_meta("race_checkpoint", 0)
	rival.set_meta("race_lap", 1)
	rival.set_meta("race_finished", false)
	opponents.append(rival)
	derby_total_opponents = maxi(derby_total_opponents, opponents.size())
	if current_mode == "DERBY":
		derby_round_active = true
	_update_opponent_counter()

func _dev_add_cash() -> void:
	wallet += 10000
	_save_progress()
func _add_developer_toggle(parent: Control, caption: String, setting_key: String, at: Vector2) -> void:
	var toggle := CheckButton.new()
	toggle.text = caption
	toggle.position = at
	toggle.size = Vector2(510, 42)
	toggle.button_pressed = bool(vr_preview_settings.get(setting_key, false))
	toggle.add_theme_font_size_override("font_size", 17)
	toggle.toggled.connect(func(enabled: bool): _set_vr_preview_setting(setting_key, enabled))
	parent.add_child(toggle)

func _set_vr_preview_setting(setting_key: String, enabled: bool) -> void:
	vr_preview_settings[setting_key] = enabled
	_save_progress()

func _select_vr_preview_profile(profile: String) -> void:
	vr_preview_profile = profile
	_save_progress()
	if is_instance_valid(vr_preview_profile_label):
		vr_preview_profile_label.text = "SELECTED PRESET  ·  %s" % vr_preview_profile

func _close_developer_lab() -> void:
	if is_instance_valid(developer_lab_root):
		developer_lab_root.queue_free()
	developer_lab_root = null

func _open_vr_preview() -> void:
	_build_vr_preview(vr_preview_profile)

func _build_vr_preview(profile: String) -> void:
	if not developer_mode_enabled:
		return
	vr_preview_profile = profile
	vr_preview_active = true
	vr_preview_yaw = 0.0
	vr_preview_pitch = 0.0
	vr_preview_cameras.clear()
	vr_preview_stats_label = null
	vr_preview_stats_timer = 0.0
	if is_instance_valid(developer_lab_root):
		developer_lab_root.visible = false

	var root := Control.new()
	root.name = "VRVisualPreview"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	screen_layer.add_child(root)
	vr_preview_root = root

	var background := ColorRect.new()
	background.color = Color(0.008, 0.011, 0.016, 1.0)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(background)

	var heading := Label.new()
	heading.text = "VR DISPLAY PREVIEW  ·  %s" % profile
	heading.position = Vector2(42, 18)
	heading.size = Vector2(780, 40)
	heading.add_theme_font_size_override("font_size", 27)
	heading.add_theme_color_override("font_color", Color(0.93, 0.96, 0.99))
	root.add_child(heading)

	var hint := Label.new()
	hint.text = "SIMULATED STEREO VIEW  ·  %s" % ("DRAG TO LOOK AROUND" if bool(vr_preview_settings.get("head_look", true)) else "HEAD-LOOK SIMULATION OFF")
	hint.position = Vector2(45, 59)
	hint.size = Vector2(820, 26)
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color(0.54, 0.65, 0.74))
	root.add_child(hint)

	var back_button := Button.new()
	back_button.text = "BACK TO LAB"
	back_button.position = Vector2(1060, 18)
	back_button.size = Vector2(175, 45)
	back_button.pressed.connect(_close_vr_preview)
	root.add_child(back_button)

	_build_vr_preview_eye(root, Vector2(72, 105), "LEFT EYE", -0.035, profile)
	_build_vr_preview_eye(root, Vector2(658, 105), "RIGHT EYE", 0.035, profile)

	if bool(vr_preview_settings.get("debug_stats", true)):
		vr_preview_stats_label = Label.new()
		vr_preview_stats_label.text = "LOCAL PREVIEW  ·  %d FPS" % Engine.get_frames_per_second()
		vr_preview_stats_label.position = Vector2(865, 666)
		vr_preview_stats_label.size = Vector2(355, 24)
		vr_preview_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		vr_preview_stats_label.add_theme_font_size_override("font_size", 13)
		vr_preview_stats_label.add_theme_color_override("font_color", Color(0.51, 0.69, 0.58))
		root.add_child(vr_preview_stats_label)

	var bottom_hint := Label.new()
	bottom_hint.text = "VISUAL MOCK-UP ONLY  ·  NO HEADSET TRACKING, OPENXR OR REAL DEVICE OPTICS"
	bottom_hint.position = Vector2(45, 666)
	bottom_hint.size = Vector2(780, 24)
	bottom_hint.add_theme_font_size_override("font_size", 12)
	bottom_hint.add_theme_color_override("font_color", Color(0.43, 0.49, 0.56))
	root.add_child(bottom_hint)

func _build_vr_preview_eye(parent: Control, at: Vector2, eye_name: String, eye_offset: float, profile: String) -> void:
	var frame := Panel.new()
	frame.position = at
	frame.size = Vector2(550, 525)
	frame.clip_contents = true
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = Color(0.015, 0.020, 0.027, 1.0)
	frame_style.border_color = Color(0.21, 0.28, 0.36, 1.0)
	frame_style.set_border_width_all(3)
	frame_style.set_corner_radius_all(42 if profile != "QUEST 3" else 32)
	frame.add_theme_stylebox_override("panel", frame_style)
	parent.add_child(frame)

	var viewport_container := SubViewportContainer.new()
	viewport_container.position = Vector2(12, 12)
	viewport_container.size = Vector2(526, 501)
	viewport_container.stretch = true
	frame.add_child(viewport_container)

	var viewport := SubViewport.new()
	viewport.size = Vector2i(800, 760)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport_container.add_child(viewport)
	_build_vr_preview_world(viewport, eye_offset, profile)

	var eye_label := Label.new()
	eye_label.text = eye_name
	eye_label.position = Vector2(20, 17)
	eye_label.size = Vector2(120, 22)
	eye_label.add_theme_font_size_override("font_size", 12)
	eye_label.add_theme_color_override("font_color", Color(0.78, 0.83, 0.88))
	frame.add_child(eye_label)

	if bool(vr_preview_settings.get("floating_hud", true)):
		var hud := Label.new()
		hud.text = "DRIVEMASTER  ·  READY\nSPEED  000 KM/H"
		hud.position = Vector2(27, 55)
		hud.size = Vector2(255, 54)
		hud.add_theme_font_size_override("font_size", 15)
		hud.add_theme_color_override("font_color", Color(0.75, 0.94, 0.79))
		frame.add_child(hud)

	if bool(vr_preview_settings.get("controller_pointer", false)):
		var pointer := Label.new()
		pointer.text = "+"
		pointer.position = Vector2(255, 245)
		pointer.size = Vector2(40, 40)
		pointer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pointer.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		pointer.add_theme_font_size_override("font_size", 29)
		pointer.add_theme_color_override("font_color", Color(0.80, 0.98, 0.84))
		frame.add_child(pointer)

	if bool(vr_preview_settings.get("controller_markers", true)):
		var left_controller := Label.new()
		left_controller.text = "L  CONTROLLER"
		left_controller.position = Vector2(22, 474)
		left_controller.size = Vector2(150, 25)
		left_controller.add_theme_font_size_override("font_size", 11)
		left_controller.add_theme_color_override("font_color", Color(0.72, 0.78, 0.86))
		frame.add_child(left_controller)

		var right_controller := Label.new()
		right_controller.text = "CONTROLLER  R"
		right_controller.position = Vector2(370, 474)
		right_controller.size = Vector2(150, 25)
		right_controller.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		right_controller.add_theme_font_size_override("font_size", 11)
		right_controller.add_theme_color_override("font_color", Color(0.72, 0.78, 0.86))
		frame.add_child(right_controller)

	if bool(vr_preview_settings.get("comfort_vignette", false)):
		var vignette_color := Color(0.0, 0.0, 0.0, 0.42)
		var top_vignette := ColorRect.new()
		top_vignette.color = vignette_color
		top_vignette.position = Vector2(12, 12)
		top_vignette.size = Vector2(526, 34)
		frame.add_child(top_vignette)
		var bottom_vignette := ColorRect.new()
		bottom_vignette.color = vignette_color
		bottom_vignette.position = Vector2(12, 479)
		bottom_vignette.size = Vector2(526, 34)
		frame.add_child(bottom_vignette)
		var left_vignette := ColorRect.new()
		left_vignette.color = vignette_color
		left_vignette.position = Vector2(12, 12)
		left_vignette.size = Vector2(32, 501)
		frame.add_child(left_vignette)
		var right_vignette := ColorRect.new()
		right_vignette.color = vignette_color
		right_vignette.position = Vector2(506, 12)
		right_vignette.size = Vector2(32, 501)
		frame.add_child(right_vignette)

func _build_vr_preview_world(viewport: SubViewport, eye_offset: float, profile: String) -> void:
	var world := Node3D.new()
	viewport.add_child(world)

	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.12, 0.24, 0.40)
	sky_material.sky_horizon_color = Color(0.65, 0.72, 0.79)
	sky_material.ground_bottom_color = Color(0.10, 0.12, 0.13)
	sky_material.ground_horizon_color = Color(0.42, 0.46, 0.48)
	sky.sky_material = sky_material
	environment.sky = sky
	world_environment.environment = environment
	world.add_child(world_environment)

	var sunlight := DirectionalLight3D.new()
	sunlight.rotation_degrees = Vector3(-42, -28, 0)
	sunlight.light_energy = 1.15
	world.add_child(sunlight)

	var camera := Camera3D.new()
	camera.position = Vector3(eye_offset, 1.55, 3.0)
	camera.fov = 92.0 if profile == "QUEST 3" else 88.0
	camera.current = true
	world.add_child(camera)
	vr_preview_cameras.append(camera)

	var ground := MeshInstance3D.new()
	var ground_mesh := PlaneMesh.new()
	ground_mesh.size = Vector2(180, 190)
	ground.mesh = ground_mesh
	ground.position = Vector3(0, -1.08, -78)
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color(0.18, 0.23, 0.18)
	ground_material.roughness = 1.0
	ground.material_override = ground_material
	world.add_child(ground)

	var road := MeshInstance3D.new()
	var road_mesh := PlaneMesh.new()
	road_mesh.size = Vector2(12, 190)
	road.mesh = road_mesh
	road.position = Vector3(0, -1.045, -78)
	var road_material := StandardMaterial3D.new()
	road_material.albedo_color = Color(0.105, 0.12, 0.135)
	road_material.roughness = 0.96
	road.material_override = road_material
	world.add_child(road)

	for dash_index in range(13):
		_add_vr_preview_box(world, Vector3(0.18, 0.025, 3.2), Vector3(0, -1.02, -dash_index * 13.0 - 5.0), Color(0.84, 0.82, 0.68))

	for side in [-1.0, 1.0]:
		_add_vr_preview_box(world, Vector3(0.34, 0.85, 180), Vector3(side * 6.5, -0.58, -78), Color(0.34, 0.37, 0.39))
		for building_index in range(8):
			var building_height := 3.5 + float((building_index * 3) % 5)
			var building_depth := -18.0 - float(building_index) * 19.0
			var building_width := 4.5 + float(building_index % 3)
			var building_color := Color(0.25, 0.30, 0.35) if building_index % 2 == 0 else Color(0.38, 0.36, 0.32)
			_add_vr_preview_box(world, Vector3(building_width, building_height, 7.0), Vector3(side * 15.0, building_height * 0.5 - 1.05, building_depth), building_color)

	# Simple cockpit pieces establish a driver's eye-level viewpoint.
	_add_vr_preview_box(world, Vector3(5.2, 0.48, 1.05), Vector3(0, -0.25, 2.28), Color(0.025, 0.033, 0.042))
	_add_vr_preview_box(world, Vector3(2.8, 0.24, 1.15), Vector3(0, -0.53, 1.22), Color(0.035, 0.043, 0.050))
	var steering_wheel := MeshInstance3D.new()
	var steering_mesh := TorusMesh.new()
	steering_mesh.inner_radius = 0.39
	steering_mesh.outer_radius = 0.47
	steering_wheel.mesh = steering_mesh
	steering_wheel.position = Vector3(0, 0.20, 2.0)
	steering_wheel.rotation_degrees = Vector3(90, 0, 0)
	var wheel_material := StandardMaterial3D.new()
	wheel_material.albedo_color = Color(0.045, 0.052, 0.061)
	wheel_material.metallic = 0.18
	wheel_material.roughness = 0.36
	steering_wheel.material_override = wheel_material
	world.add_child(steering_wheel)

	if bool(vr_preview_settings.get("floating_hud", true)):
		var floating_hud := Label3D.new()
		floating_hud.text = "DRIVEMASTER VR  ·  PREVIEW\n0 KM/H  ·  READY"
		floating_hud.position = Vector3(-2.5, 2.35, -7.0)
		floating_hud.font_size = 34
		floating_hud.modulate = Color(0.70, 0.96, 0.77)
		floating_hud.outline_size = 8
		world.add_child(floating_hud)

func _add_vr_preview_box(parent: Node3D, dimensions: Vector3, at: Vector3, tint: Color) -> void:
	var part := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = dimensions
	part.mesh = box
	part.position = at
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.9
	part.material_override = material
	parent.add_child(part)

func _apply_vr_preview_camera_rotation() -> void:
	for camera in vr_preview_cameras:
		if is_instance_valid(camera):
			camera.rotation_degrees = Vector3(vr_preview_pitch, vr_preview_yaw, 0)

func _close_vr_preview() -> void:
	vr_preview_active = false
	vr_preview_cameras.clear()
	vr_preview_stats_label = null
	if is_instance_valid(vr_preview_root):
		vr_preview_root.queue_free()
	vr_preview_root = null
	if is_instance_valid(developer_lab_root):
		developer_lab_root.visible = true

func _build_garage() -> void:
	preview_car = null
	garage_preview_container = null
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
	garage_preview_container = viewport_container
	var viewport := SubViewport.new()
	# The old 1000x430 off-screen preview was unnecessarily expensive on phones.
	viewport.size = Vector2i(640, 276) if OS.has_feature("mobile") else Vector2i(1000, 430)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.msaa_3d = Viewport.MSAA_DISABLED
	if OS.has_feature("mobile"):
		viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		viewport.scaling_3d_scale = 0.72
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
	key_light.shadow_enabled = not OS.has_feature("mobile")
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
		0
	]
	stats.position = Vector2(18, 344)
	stats.size = Vector2(760, 28)
	stats.add_theme_font_size_override("font_size", 16)
	panel.add_child(stats)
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
	var upgrade_names := ["ENGINE", "HANDLING"]
	var upgrade_kinds := ["engine", "handling"]
	var upgrade_x := [18.0, 278.0]
	for i in range(upgrade_kinds.size()):
		var kind: String = upgrade_kinds[i]
		var level := int(levels[kind])
		var cost := _upgrade_cost(kind, level)
		var upgrade := Button.new()
		upgrade.text = "%s  %d/5\nUPGRADE  $%s" % [upgrade_names[i], level, _format_cash(cost)]
		upgrade.position = Vector2(upgrade_x[i], 455)
		upgrade.size = Vector2(242, 56)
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
	action.position = Vector2(18, 522)
	action.size = Vector2(757, 42)
	action.add_theme_font_size_override("font_size", 19)
	panel.add_child(action)
	_apply_ui_theme(root)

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
	if loaded_upgrades is Dictionary:
		car_upgrades = loaded_upgrades
	if loaded_paints is Dictionary:
		car_paints = loaded_paints
	if loaded_rims is Dictionary:
		car_rims = loaded_rims
	if loaded_kits is Dictionary:
		car_kits = loaded_kits
	developer_mode_enabled = bool(save.get_value("developer", "enabled", false))
	var loaded_profile := str(save.get_value("developer", "preview_profile", "QUEST 3S"))
	if loaded_profile in ["QUEST 2", "QUEST 3", "QUEST 3S"]:
		vr_preview_profile = loaded_profile
	var loaded_preview_settings: Variant = save.get_value("developer", "preview_settings", {})
	if loaded_preview_settings is Dictionary:
		for setting_key in vr_preview_settings.keys():
			if loaded_preview_settings.has(setting_key):
				vr_preview_settings[setting_key] = bool(loaded_preview_settings[setting_key])

func _save_progress() -> void:
	var save := ConfigFile.new()
	save.set_value("career", "cash", wallet)
	save.set_value("garage", "owned", owned_cars)
	save.set_value("garage", "selected", selected_car_index)
	save.set_value("garage", "upgrades", car_upgrades)
	save.set_value("garage", "paints", car_paints)
	save.set_value("garage", "rims", car_rims)
	save.set_value("garage", "kits", car_kits)
	save.set_value("developer", "enabled", developer_mode_enabled)
	save.set_value("developer", "preview_profile", vr_preview_profile)
	save.set_value("developer", "preview_settings", vr_preview_settings)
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
	var defaults := {"engine": 0, "handling": 0}
	var raw: Variant = car_upgrades.get(str(index), {})
	if raw is Dictionary:
		for kind in defaults.keys():
			defaults[kind] = clampi(int(raw.get(kind, 0)), 0, 5)
	return defaults

func _upgrade_cost(kind: String, level: int) -> int:
	var base := 3500
	if kind == "handling":
		base = 3000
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
	game_started = false
	game_result_shown = false
	for child in get_children():
		if child != screen_layer and child != music_player and child != crash_player:
			child.queue_free()
	for child in screen_layer.get_children():
		child.queue_free()
	player = null
	cockpit_view = false
	camera_view_mode = 0
	camera_mode_buttons.clear()
	game_camera = null
	opponents.clear()
	camera_rig = null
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
	for child in get_children():
		if child != screen_layer and child != music_player and child != crash_player:
			child.queue_free()
	for child in screen_layer.get_children():
		child.queue_free()
	cockpit_view = false
	camera_view_mode = 0
	camera_mode_buttons.clear()
	node_beam_mesh = null
	game_camera = null
	current_mode = mode
	game_started = true
	game_result_shown = false
	derby_round_active = false
	reward_paid_this_event = false
	opponent_corner_label = null
	derby_total_opponents = 0
	_build_loading_screen()
	await get_tree().process_frame
	_set_loading_status("BUILDING WORLD  ·  PLEASE WAIT")
	touch_points.clear()
	touch_accel = false
	touch_reverse = false
	steer_axis = 0.0
	race_finished = false
	race_ai_finished = false
	elapsed = 0.0
	opponents.clear()
	await _build_world()
	if not game_started:
		return
	if current_mode == "RACE":
		_set_loading_status("PREPARING RACE ROUTE")
		_build_race_route()
	_set_loading_status("BUILDING PLAYER CAR")
	_build_player()
	await get_tree().process_frame
	if current_mode == "DERBY" or current_mode == "RACE":
		_set_loading_status("BUILDING OPPONENT CARS")
		await _build_opponents()
		if current_mode == "DERBY":
			derby_round_active = opponents.size() > 0
	_set_loading_status("STARTING CAMERA AND CONTROLS")
	_build_camera()
	_build_ui()
	await get_tree().process_frame
	var loading_screen := screen_layer.get_node_or_null("LoadingScreen")
	if is_instance_valid(loading_screen):
		loading_screen.queue_free()

func _physics_process(delta: float) -> void:
	if not game_started or not is_instance_valid(player):
		return
	elapsed += delta
	_drive_player(delta)
	if current_mode == "FREE DRIVE":
		_update_city_runtime_visibility()
	_update_camera(delta)
	_update_hud()
	if developer_ai_enabled:
		for rival in opponents.duplicate():
			if is_instance_valid(rival):
				_drive_ai(rival, delta)
	if not game_started:
		return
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
	city_tiles.clear()
	city_tile_centers.clear()
	city_collision_shapes.clear()
	active_city_collision_index = -1
	_set_loading_status("LOADING CITY MODEL  ·  PLEASE WAIT")
	var city_packed := load("res://assets/environment/city.glb") as PackedScene
	if city_packed == null:
		push_error("DriveMaster city asset is missing or could not be imported; using the legacy generated city.")
		await _build_legacy_free_drive_map()
		return

	var first_city := city_packed.instantiate() as Node3D
	if first_city == null:
		push_error("DriveMaster city GLB did not instantiate as Node3D; using the legacy generated city.")
		await _build_legacy_free_drive_map()
		return
	first_city.name = "NewYorkCity"
	first_city.scale *= CITY_ENVIRONMENT_SCALE
	add_child(first_city)
	_play_city_animations(first_city)

	var city_bounds := _get_city_local_bounds(first_city)
	if city_bounds.size.x <= 0.0 or city_bounds.size.z <= 0.0:
		push_error("DriveMaster city GLB has no usable mesh bounds; using the legacy generated city.")
		first_city.queue_free()
		await _build_legacy_free_drive_map()
		return

	# Derive tile spacing from the imported scene so different city assets
	# connect edge-to-edge without assuming the previous 400 m map dimensions.
	var center_shift := Vector3(-city_bounds.get_center().x * CITY_ENVIRONMENT_SCALE, 0.0, -city_bounds.get_center().z * CITY_ENVIRONMENT_SCALE)
	var tile_step := Vector3(maxf(city_bounds.size.x * CITY_ENVIRONMENT_SCALE, 1.0), 0.0, maxf(city_bounds.size.z * CITY_ENVIRONMENT_SCALE, 1.0))
	first_city.position += center_shift
	_find_city_road_spawn(first_city, city_bounds)
	_configure_city_tile_rendering(first_city)

	_set_loading_status("BUILDING CITY COLLISION  ·  PLEASE WAIT")
	var shared_city_collision := _build_city_collision_shape(first_city)
	if shared_city_collision == null:
		push_error("Could not generate collision geometry for the imported city.")
		first_city.queue_free()
		await _build_legacy_free_drive_map()
		return
	var first_collision := _attach_city_collision(first_city, shared_city_collision)
	city_tiles.append(first_city)
	city_tile_centers.append(Vector3.ZERO)
	city_collision_shapes.append(first_collision)

	# New York City is loaded from the dedicated GitHub Release; included traffic animations are started on the city scene.
	print("DriveMaster loaded New York City; environment scale=", CITY_ENVIRONMENT_SCALE, " spacing=", tile_step, " source mesh bounds=", city_bounds)


func _play_city_animations(city_root: Node3D) -> void:
	var animation_players := city_root.find_children("*", "AnimationPlayer", true, false)
	var started_count := 0
	for item in animation_players:
		var animation_player := item as AnimationPlayer
		if animation_player == null:
			continue
		for animation_name in animation_player.get_animation_list():
			var animation := animation_player.get_animation(animation_name)
			if animation == null or animation.get_track_count() == 0:
				continue
			animation.loop_mode = Animation.LOOP_LINEAR
			animation_player.play(animation_name)
			started_count += 1
			print("City traffic animation started: ", animation_name, " tracks=", animation.get_track_count())
	if started_count == 0:
		push_warning("New York City contains no playable AnimationPlayer tracks on this tile.")


func _find_city_road_spawn(city_root: Node3D, city_bounds: AABB) -> void:
	# Find a flat road surface in the imported city so the player starts on the street.
	var root_inverse := city_root.global_transform.affine_inverse()
	var best_bounds := AABB()
	var best_score := -INF
	var best_found := false
	var best_named_road := false
	for item in city_root.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := item as MeshInstance3D
		if mesh_node == null or mesh_node.mesh == null:
			continue
		var mesh_to_root := root_inverse * mesh_node.global_transform
		var mesh_bounds: AABB = mesh_to_root * mesh_node.mesh.get_aabb()
		var area := mesh_bounds.size.x * mesh_bounds.size.z
		if area < 2.5 or mesh_bounds.size.y > 1.2:
			continue
		var label := str(mesh_node.name).to_lower()
		var ancestor: Node = mesh_node.get_parent()
		while ancestor != null and ancestor != city_root:
			label += " " + str(ancestor.name).to_lower()
			ancestor = ancestor.get_parent()
		var named_road := label.contains("road") or label.contains("street") or label.contains("asphalt") or label.contains("lane") or label.contains("pavement")
		for surface_index in range(mesh_node.mesh.get_surface_count()):
			var material := mesh_node.get_active_material(surface_index)
			if material != null:
				var material_name := material.resource_name.to_lower()
				named_road = named_road or material_name.contains("road") or material_name.contains("street") or material_name.contains("asphalt")
		var center := mesh_bounds.get_center()
		var center_distance := Vector2(center.x - city_bounds.get_center().x, center.z - city_bounds.get_center().z).length()
		var score := area / (1.0 + center_distance * 0.08)
		if named_road:
			score += 1000.0
		elif center.y > city_bounds.position.y + 2.5 or center_distance > maxf(city_bounds.size.x, city_bounds.size.z) * 0.45:
			continue
		if score > best_score:
			best_score = score
			best_bounds = mesh_bounds
			best_named_road = named_road
			best_found = true
	if best_found:
		var road_center := best_bounds.get_center()
		free_drive_spawn_position = city_root.to_global(Vector3(road_center.x, best_bounds.position.y + 1.5 / CITY_ENVIRONMENT_SCALE, road_center.z))
		free_drive_spawn_yaw = PI * 0.5 if best_bounds.size.x > best_bounds.size.z else 0.0
		print("Free-drive spawn selected from ", "named road" if best_named_road else "flat street surface", ": ", free_drive_spawn_position)
	else:
		var fallback_center := city_bounds.get_center()
		free_drive_spawn_position = city_root.to_global(Vector3(fallback_center.x, city_bounds.position.y + 1.5 / CITY_ENVIRONMENT_SCALE, fallback_center.z))
		free_drive_spawn_yaw = 0.0
		push_warning("No road mesh was identified; using the center of the imported city tile as fallback spawn.")

func _get_city_local_bounds(city_root: Node3D) -> AABB:
	var combined := AABB()
	var found_mesh := false
	var root_inverse := city_root.global_transform.affine_inverse()
	for item in city_root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := item as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		var mesh_to_root := root_inverse * mesh_instance.global_transform
		var transformed_bounds: AABB = mesh_to_root * mesh_instance.mesh.get_aabb()
		if not found_mesh:
			combined = transformed_bounds
			found_mesh = true
		else:
			combined = combined.merge(transformed_bounds)
	return combined


func _build_city_collision_shape(city_root: Node3D) -> ConcavePolygonShape3D:
	var all_faces := PackedVector3Array()
	var root_inverse := city_root.global_transform.affine_inverse()
	for item in city_root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := item as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		var mesh_faces := mesh_instance.mesh.get_faces()
		if mesh_faces.is_empty():
			continue
		var mesh_to_root := root_inverse * mesh_instance.global_transform
		for vertex in mesh_faces:
			all_faces.append(mesh_to_root * vertex)
	if all_faces.size() < 3:
		return null
	var collision := ConcavePolygonShape3D.new()
	collision.set_faces(all_faces)
	return collision


func _attach_city_collision(city_root: Node3D, shared_shape: ConcavePolygonShape3D) -> CollisionShape3D:
	var city_body := StaticBody3D.new()
	city_body.name = "CityCollision"
	city_body.collision_layer = 1
	city_body.collision_mask = 0
	city_root.add_child(city_body)
	var collision_node := CollisionShape3D.new()
	collision_node.name = "CityMeshCollider"
	collision_node.shape = shared_shape
	city_body.add_child(collision_node)
	return collision_node


func _configure_city_tile_rendering(city_root: Node3D) -> void:
	if not OS.has_feature("mobile"):
		return
	# Keep every imported city mesh visible at all distances. Only disable
	# static-mesh shadows on mobile; distance culling made the map vanish.
	for item in city_root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := item as MeshInstance3D
		if mesh_instance == null:
			continue
		mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _update_city_runtime_visibility() -> void:
	if city_tiles.is_empty() or not is_instance_valid(player):
		return
	var position := player.global_position
	var closest_index := 0
	var closest_distance := INF
	for i in range(city_tiles.size()):
		var center: Vector3 = city_tile_centers[i]
		var dx := position.x - center.x
		var dz := position.z - center.z
		var distance_squared := dx * dx + dz * dz
		if distance_squared < closest_distance:
			closest_distance = distance_squared
			closest_index = i
		# Never hide a city tile based on distance; keep the complete map visible.
		city_tiles[i].visible = true
	if closest_index != active_city_collision_index:
		for i in range(city_collision_shapes.size()):
			var shape := city_collision_shapes[i]
			if is_instance_valid(shape):
				shape.set_deferred("disabled", i != closest_index)
		active_city_collision_index = closest_index


func _build_legacy_free_drive_map() -> void:
	# Minimal safe fallback if the imported city asset cannot be loaded.
	# The normal path loads one imported city scene.
	var fallback_floor := StaticBody3D.new()
	fallback_floor.name = "LegacyFallbackFloor"
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(800.0, 800.0)
	floor_mesh.mesh = plane
	var floor_material := StandardMaterial3D.new()
	floor_material.albedo_color = Color(0.12, 0.14, 0.15)
	floor_material.roughness = 0.92
	floor_mesh.material_override = floor_material
	fallback_floor.add_child(floor_mesh)
	var floor_collider := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(800.0, 1.0, 800.0)
	floor_collider.shape = floor_shape
	floor_collider.position.y = -0.5
	fallback_floor.add_child(floor_collider)
	add_child(fallback_floor)
	await get_tree().process_frame


func _add_city_building(center: Vector3, width: float, height: float, depth: float, style: int, building_materials: Array[StandardMaterial3D], glass: StandardMaterial3D, window_transforms: Array[Transform3D]) -> void:
	var material: StandardMaterial3D = building_materials[style]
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
		for side_col in range(maxi(1, int(depth / 5.0))):
			var z := -depth * 0.5 + 2.5 + side_col * 5.0
			window_transforms.append(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(center.x - width * 0.501, y, center.z + z)))
			window_transforms.append(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(center.x + width * 0.501, y, center.z + z)))
	# Add a lit ground-floor storefront, an illuminated sign and a rooftop service block.
	var storefront := MeshInstance3D.new()
	var storefront_mesh := BoxMesh.new()
	storefront_mesh.size = Vector3(width * 0.76, 2.25, 0.20)
	storefront.mesh = storefront_mesh
	storefront.position = Vector3(0, -height * 0.5 + 1.55, -depth * 0.5 - 0.15)
	storefront.material_override = glass
	building.add_child(storefront)
	var sign_mesh := BoxMesh.new()
	sign_mesh.size = Vector3(width * 0.58, 0.48, 0.16)
	var sign := MeshInstance3D.new()
	sign.mesh = sign_mesh
	sign.position = Vector3(0, -height * 0.5 + 3.05, -depth * 0.5 - 0.18)
	var sign_material := StandardMaterial3D.new()
	sign_material.albedo_color = [Color(0.12, 0.66, 0.48), Color(0.78, 0.48, 0.16), Color(0.22, 0.48, 0.78), Color(0.68, 0.25, 0.28)][style]
	sign_material.emission_enabled = true
	sign_material.emission = sign_material.albedo_color
	sign_material.emission_energy_multiplier = 0.45
	sign.material_override = sign_material
	building.add_child(sign)
	var roof_unit := MeshInstance3D.new()
	var roof_mesh := BoxMesh.new()
	roof_mesh.size = Vector3(width * 0.28, 1.8, depth * 0.28)
	roof_unit.mesh = roof_mesh
	roof_unit.position = Vector3(width * 0.20, height * 0.5 + 0.9, depth * 0.14)
	roof_unit.material_override = building_materials[(style + 1) % building_materials.size()]
	building.add_child(roof_unit)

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
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = 1.18
	env.ambient_light_color = Color(0.78, 0.82, 0.90)
	env.ambient_light_color = Color(0.82, 0.88, 1.0)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.16
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.04
	env.adjustment_saturation = 1.14
	env.fog_enabled = not OS.has_feature("mobile")
	env.fog_light_color = Color(0.54, 0.63, 0.72)
	env.fog_density = 0.0012
	env.fog_sky_affect = 0.22
	env.glow_enabled = true
	env.glow_intensity = 0.28
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.25
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_energy = 1.72
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0 if OS.has_feature("mobile") else 150.0
	sun.shadow_bias = 0.035
	sun.shadow_normal_bias = 1.6
	add_child(sun)
	var fill_light := DirectionalLight3D.new()
	fill_light.rotation_degrees = Vector3(-24, 152, 0)
	fill_light.light_color = Color(0.60, 0.76, 1.0)
	fill_light.light_energy = 0.32
	fill_light.shadow_enabled = false
	add_child(fill_light)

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

func _apply_vehicle_world_scale(car: RigidBody3D) -> void:
	# Godot does not support scaling a RigidBody3D reliably. Scale its visual
	# hierarchy separately and resize each box collider explicitly instead.
	var visual_root := Node3D.new()
	visual_root.name = "VehicleVisualRoot"
	car.add_child(visual_root)
	var children := car.get_children()
	var scaled_colliders := 0
	for child in children:
		if child == visual_root:
			continue
		if child is CollisionShape3D:
			var collision := child as CollisionShape3D
			collision.position *= VEHICLE_VISUAL_SCALE
			if collision.shape is BoxShape3D:
				var box := (collision.shape as BoxShape3D).duplicate() as BoxShape3D
				box.size *= VEHICLE_VISUAL_SCALE
				collision.shape = box
				scaled_colliders += 1
		elif child is Node3D and not (child is AudioStreamPlayer3D):
			child.reparent(visual_root, false)
	visual_root.scale = Vector3.ONE * VEHICLE_VISUAL_SCALE
	car.set_meta("vehicle_visual_root", visual_root)
	car.set_meta("vehicle_world_scale", VEHICLE_VISUAL_SCALE)
	print("Vehicle world scale applied: ", car.name, " visual_scale=", VEHICLE_VISUAL_SCALE, " box_colliders=", scaled_colliders)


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
	# Keep the physics body at unit scale; vehicle visuals and colliders are
	# resized explicitly after construction because RigidBody3D scaling is unsupported.
	car.mass = float(profile["mass"])
	car.gravity_scale = 1.0
	car.linear_damp = 0.12
	car.angular_damp = 0.38
	car.continuous_cd = true
	car.position = at
	car.contact_monitor = true
	car.max_contacts_reported = 12
	car.collision_layer = 1
	car.collision_mask = 1
	# Garage previews are visual-only and do not create physics colliders.
	if parent != null:
		car.freeze = true
		car.gravity_scale = 0.0
		car.contact_monitor = false
		car.max_contacts_reported = 0
		car.continuous_cd = false
		car.collision_layer = 0
		car.collision_mask = 0
		parent.add_child(car)
		_build_garage_preview_visual(car, profile_index, car_length, car_width, cabin_width, cabin_length)
		_apply_vehicle_world_scale(car)
		return car
	# One stable chassis collider remains for ordinary vehicle/world collision detection.
	var chassis_collision := CollisionShape3D.new()
	var chassis_shape := BoxShape3D.new()
	chassis_shape.size = Vector3(car_width + 0.10, 0.82, car_length + 0.10)
	chassis_collision.shape = chassis_shape
	chassis_collision.position = Vector3(0, 0.66, 0)
	car.add_child(chassis_collision)
	car.set_meta("chassis_collision", chassis_collision)

	if parent == null:
		add_child(car)
	else:
		parent.add_child(car)

	var body_mesh := MeshInstance3D.new()
	var generated_shell := _create_body_shell(car_width, car_length)
	if generated_shell == null or generated_shell.get_surface_count() == 0:
		# Visible fallback keeps cars renderable even if procedural shell generation fails.
		var fallback_shell := BoxMesh.new()
		fallback_shell.size = Vector3(car_width, 0.72, car_length)
		generated_shell = ArrayMesh.new()
		var fallback_tool := SurfaceTool.new()
		fallback_tool.create_from(fallback_shell, 0)
		generated_shell = fallback_tool.commit()
	body_mesh.mesh = generated_shell
	var paint_material := StandardMaterial3D.new()
	paint_material.albedo_color = paint
	paint_material.metallic = 0.74
	paint_material.roughness = 0.19
	paint_material.clearcoat_enabled = true
	paint_material.clearcoat = 0.78
	paint_material.clearcoat_roughness = 0.18
	paint_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	body_mesh.material_override = paint_material
	body_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	car.add_child(body_mesh)
	car.set_meta("body_mesh", body_mesh)
	var upgrade_levels := _get_upgrade_levels(profile_index) if is_player else {"engine": 0, "handling": 0}
	var engine_level := int(upgrade_levels.get("engine", 0))
	var handling_level := int(upgrade_levels.get("handling", 0))
	car.set_meta("top_speed", float(profile["max_speed"]) + float(engine_level) * 1.5)
	car.set_meta("acceleration", float(profile["acceleration"]) + float(engine_level) * 1.25)
	car.set_meta("handling", float(profile["handling"]) + float(handling_level) * 0.20)
	car.set_meta("car_index", profile_index)

	# Sculpted upper body panels give each procedural car a more finished silhouette.
	var vehicle_class := str(profile.get("class", "")).to_upper()
	var hood_height := 0.76 if vehicle_class.contains("SUPERCAR") or vehicle_class.contains("HYPER") else 0.79
	_add_car_panel(car, Vector3(0, hood_height, -car_length * 0.29), Vector3(car_width * 0.94, 0.24, car_length * 0.39), paint, 0.58)
	_add_car_panel(car, Vector3(0, 0.75, car_length * 0.32), Vector3(car_width * 0.92, 0.25, car_length * 0.30), paint, 0.58)
	# Raised wheel-arch shoulders and lower sill pieces add volume without Blender meshes.
	for side in [-1.0, 1.0]:
		for wheel_z in [-car_length * 0.32, car_length * 0.32]:
			_add_ellipsoid_panel(car, Vector3(side * car_width * 0.43, 0.76, wheel_z), Vector3(0.17, 0.22, 0.58), paint.lightened(0.035), 0.48, true)
		_add_car_panel(car, Vector3(side * car_width * 0.49, 0.51, 0.02), Vector3(0.12, 0.13, car_length * 0.56), paint.darkened(0.18), 0.45)
	# Open cabin frame: transparent panes stay visible instead of being hidden by a solid cabin block.
	for side in [-1.0, 1.0]:
		_add_car_panel(car, Vector3(side * cabin_width * 0.49, 1.14, -cabin_length * 0.45), Vector3(0.12, cabin_height * 1.78, 0.13), paint.darkened(0.08), 0.35)
		_add_car_panel(car, Vector3(side * cabin_width * 0.49, 1.14, cabin_length * 0.45), Vector3(0.12, cabin_height * 1.78, 0.13), paint.darkened(0.08), 0.35)
		_add_car_panel(car, Vector3(side * cabin_width * 0.49, 1.12, 0.0), Vector3(0.11, cabin_height * 1.68, 0.11), paint.darkened(0.08), 0.35)
		_add_car_panel(car, Vector3(side * cabin_width * 0.50, 0.79, -0.06), Vector3(0.12, 0.26, cabin_length * 0.88), paint.darkened(0.10), 0.35)
	_add_car_panel(car, Vector3(0, 1.11 + cabin_height * 0.88, -0.06), Vector3(cabin_width * 0.91, 0.075, cabin_length * 0.91), paint.lightened(0.08), 0.42)
	for side in [-1.0, 1.0]:
		_add_car_panel(car, Vector3(side * car_width * 0.48, 0.64, 0.0), Vector3(0.10, 0.18, car_length * 0.34), Color(0.10, 0.12, 0.14), 0.72)
		_add_car_panel(car, Vector3(side * car_width * 0.33, 0.77, -car_length * 0.48), Vector3(0.25, 0.12, 0.07), Color(0.88, 0.94, 1.0), 0.10, true)
		_add_car_panel(car, Vector3(side * car_width * 0.33, 0.77, car_length * 0.48), Vector3(0.25, 0.11, 0.07), Color(0.90, 0.035, 0.018), 0.10, true)

	# Distinct body details by vehicle class, using only primitive meshes.
	if vehicle_class.contains("PICKUP"):
		for side in [-1.0, 1.0]:
			_add_car_panel(car, Vector3(side * car_width * 0.43, 0.91, car_length * 0.31), Vector3(0.09, 0.42, car_length * 0.29), paint.darkened(0.08), 0.42)
		_add_car_panel(car, Vector3(0, 0.86, car_length * 0.46), Vector3(car_width * 0.86, 0.38, 0.10), paint, 0.48)
		_add_car_panel(car, Vector3(0, 0.67, car_length * 0.28), Vector3(car_width * 0.72, 0.035, car_length * 0.27), Color(0.12, 0.14, 0.15), 0.72)
	elif vehicle_class.contains("ROADSTER"):
		_add_car_panel(car, Vector3(0, 1.10 + cabin_height * 0.84, 0.02), Vector3(cabin_width * 0.82, 0.045, cabin_length * 0.54), Color(0.055, 0.065, 0.075), 0.48)
	elif vehicle_class.contains("SUPERCAR") or vehicle_class.contains("HYPER") or vehicle_class.contains("EXOTIC"):
		_add_car_panel(car, Vector3(0, 0.48, -car_length * 0.48), Vector3(car_width * 0.76, 0.13, 0.20), Color(0.035, 0.045, 0.055), 0.82)
		_add_car_panel(car, Vector3(0, 0.98, car_length * 0.45), Vector3(car_width * 0.72, 0.055, 0.12), paint, 0.7)
	else:
		# Sedan and hatchback door handles and central door seams.
		for side in [-1.0, 1.0]:
			for door_z in [-cabin_length * 0.22, cabin_length * 0.30]:
				_add_car_panel(car, Vector3(side * (cabin_width * 0.51 + 0.012), 0.91, door_z), Vector3(0.035, 0.035, 0.20), Color(0.12, 0.14, 0.16), 0.78)
	# Front fascia: paired glassy lamps, grille slats and rear light bars.
	for side in [-1.0, 1.0]:
		_add_ellipsoid_panel(car, Vector3(side * car_width * 0.34, 0.76, -car_length * 0.515), Vector3(0.23, 0.14, 0.075), Color(0.78, 0.88, 1.0), 0.28, false, true)
		_add_ellipsoid_panel(car, Vector3(side * car_width * 0.34, 0.76, car_length * 0.515), Vector3(0.22, 0.105, 0.07), Color(0.95, 0.035, 0.018), 0.18, true, true)
	for grille_line in range(4):
		_add_car_panel(car, Vector3(0, 0.56 + grille_line * 0.045, -car_length * 0.532), Vector3(car_width * 0.43, 0.018, 0.035), Color(0.30, 0.34, 0.38), 0.82)
	# Four separate wheel assemblies allow visible steering and rotation.
	var wheel_pivots: Array[Node3D] = []
	var wheel_spinners: Array[Node3D] = []
	for x in [-car_width * 0.51, car_width * 0.51]:
		for z in [-car_length * 0.32, car_length * 0.32]:
			var wheel_pivot := Node3D.new()
			wheel_pivot.position = Vector3(x, 0.42, z)
			car.add_child(wheel_pivot)
			var spinner := Node3D.new()
			wheel_pivot.add_child(spinner)
			var tire := MeshInstance3D.new()
			var tire_mesh := CylinderMesh.new()
			tire_mesh.radial_segments = 20
			tire_mesh.top_radius = 0.39
			tire_mesh.bottom_radius = 0.39
			tire_mesh.height = 0.30
			tire.mesh = tire_mesh
			tire.rotation_degrees.z = 90
			var rubber := StandardMaterial3D.new()
			rubber.albedo_color = Color(0.025, 0.027, 0.03)
			rubber.roughness = 0.96
			tire.material_override = rubber
			spinner.add_child(tire)
			var hub := MeshInstance3D.new()
			var hub_mesh := CylinderMesh.new()
			hub_mesh.radial_segments = 16
			hub_mesh.top_radius = 0.19
			hub_mesh.bottom_radius = 0.19
			hub_mesh.height = 0.31
			hub.mesh = hub_mesh
			hub.rotation_degrees.z = 90
			var hub_mat := StandardMaterial3D.new()
			hub_mat.albedo_color = _get_rim_color(profile_index)
			hub_mat.metallic = 0.82
			hub_mat.roughness = 0.25
			hub.material_override = hub_mat
			spinner.add_child(hub)
			for spoke_index in range(5):
				var spoke := MeshInstance3D.new()
				var spoke_mesh := BoxMesh.new()
				spoke_mesh.size = Vector3(0.045, 0.26, 0.05)
				spoke.mesh = spoke_mesh
				spoke.position = Vector3(0, 0, 0)
				spoke.rotation.x = TAU * float(spoke_index) / 5.0
				spoke.material_override = hub_mat
				spinner.add_child(spoke)
			wheel_pivots.append(wheel_pivot)
			wheel_spinners.append(spinner)
	car.set_meta("wheel_pivots", wheel_pivots)
	car.set_meta("wheel_spinners", wheel_spinners)
	car.set_meta("wheel_spin", 0.0)

	# Simple cabin interior: dashboard, seats, steering wheel and three pedals.
	var interior_dark := Color(0.035, 0.043, 0.052)
	_add_car_panel(car, Vector3(0, 0.91, -0.47), Vector3(cabin_width * 0.94, 0.16, 0.30), interior_dark, 0.18)
	for seat_x in [-cabin_width * 0.27, cabin_width * 0.27]:
		_add_car_panel(car, Vector3(seat_x, 0.91, 0.22), Vector3(0.42, 0.68, 0.42), Color(0.07, 0.08, 0.09), 0.12)
		_add_car_panel(car, Vector3(seat_x, 1.20, 0.38), Vector3(0.42, 0.42, 0.16), Color(0.08, 0.09, 0.10), 0.12)
	var steering_wheel_visual := MeshInstance3D.new()
	var steering_ring := TorusMesh.new()
	steering_ring.inner_radius = 0.16
	steering_ring.outer_radius = 0.205
	steering_wheel_visual.mesh = steering_ring
	steering_wheel_visual.position = Vector3(-0.31, 1.12, -0.13)
	steering_wheel_visual.material_override = _make_simple_material(Color(0.018, 0.022, 0.027), 0.28)
	car.add_child(steering_wheel_visual)
	car.set_meta("steering_wheel_visual", steering_wheel_visual)
	var pedal_visuals: Array[Node3D] = []
	for pedal_index in range(3):
		var pedal := MeshInstance3D.new()
		var pedal_mesh := BoxMesh.new()
		pedal_mesh.size = Vector3(0.13, 0.055, 0.19)
		pedal.mesh = pedal_mesh
		pedal.position = Vector3(-0.22 + pedal_index * 0.22, 0.59, 0.47)
		pedal.rotation.x = -0.22
		pedal.material_override = _make_simple_material(Color(0.30, 0.33, 0.36), 0.72)
		car.add_child(pedal)
		pedal_visuals.append(pedal)
	car.set_meta("pedal_visuals", pedal_visuals)

	# Headlamp housings and real spotlights; only the player's lights are switchable.
	var headlight_nodes: Array[SpotLight3D] = []
	for side in [-1.0, 1.0]:
		var lamp := SpotLight3D.new()
		lamp.position = Vector3(side * car_width * 0.33, 0.80, -car_length * 0.525)
		lamp.rotation_degrees = Vector3(0, 0, 0)
		lamp.light_color = Color(0.82, 0.91, 1.0)
		lamp.light_energy = 8.5
		lamp.spot_range = 58.0
		lamp.spot_angle = 46.0
		lamp.spot_attenuation = 0.82
		lamp.visible = is_player and headlights_enabled
		car.add_child(lamp)
		headlight_nodes.append(lamp)
	car.set_meta("headlight_nodes", headlight_nodes)
	# Grille, intake, mirrors, door seams and aerodynamic trim.
	var dark_trim := Color(0.025, 0.032, 0.04)
	_add_car_panel(car, Vector3(0, 0.59, -car_length * 0.525), Vector3(car_width * 0.48, 0.19, 0.07), dark_trim, 0.45)
	_add_car_panel(car, Vector3(0, 0.48, -car_length * 0.54), Vector3(car_width * 0.72, 0.09, 0.12), Color(0.10, 0.12, 0.14), 0.85)
	_add_car_panel(car, Vector3(0, 0.50, car_length * 0.535), Vector3(car_width * 0.72, 0.09, 0.12), Color(0.10, 0.12, 0.14), 0.85)
	for side in [-1.0, 1.0]:
		_add_car_panel(car, Vector3(side * car_width * 0.52, 1.02, -0.30), Vector3(0.20, 0.10, 0.16), paint, 0.65)
		_add_car_panel(car, Vector3(side * car_width * 0.53, 0.96, -0.30), Vector3(0.11, 0.08, 0.10), dark_trim, 0.82)
		_add_car_panel(car, Vector3(side * car_width * 0.505, 0.78, 0.02), Vector3(0.035, 0.025, 0.42), dark_trim, 0.75)
	# Glazing is fitted inside the cabin frame, not floating outside it.
	var glass_material := StandardMaterial3D.new()
	glass_material.albedo_color = Color(0.075, 0.16, 0.21, 0.78)
	glass_material.metallic = 0.18
	glass_material.roughness = 0.16
	glass_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var glass_center_y := 1.12 + cabin_height * 0.12
	var glass_height := cabin_height * 1.36
	var windshield := MeshInstance3D.new()
	var windshield_mesh := BoxMesh.new()
	windshield_mesh.size = Vector3(cabin_width * 0.88, glass_height, 0.045)
	windshield.mesh = windshield_mesh
	windshield.position = Vector3(0, glass_center_y, -cabin_length * 0.455)
	windshield.rotation.x = deg_to_rad(-12)
	windshield.material_override = glass_material
	car.add_child(windshield)
	var rear_glass := MeshInstance3D.new()
	var rear_mesh := BoxMesh.new()
	rear_mesh.size = Vector3(cabin_width * 0.84, glass_height * 0.92, 0.045)
	rear_glass.mesh = rear_mesh
	rear_glass.position = Vector3(0, glass_center_y, cabin_length * 0.455)
	rear_glass.rotation.x = deg_to_rad(12)
	rear_glass.material_override = glass_material
	car.add_child(rear_glass)
	for side in [-1.0, 1.0]:
		var side_window := MeshInstance3D.new()
		var window_mesh := BoxMesh.new()
		window_mesh.size = Vector3(0.035, glass_height * 0.96, cabin_length * 0.78)
		side_window.mesh = window_mesh
		side_window.position = Vector3(side * cabin_width * 0.455, glass_center_y, 0.0)
		side_window.material_override = glass_material
		car.add_child(side_window)
		_add_car_panel(car, Vector3(side * car_width * 0.505, 0.72, 0.0), Vector3(0.028, 0.028, 0.62), Color(0.76, 0.79, 0.82), 0.82)
		_add_car_panel(car, Vector3(side * car_width * 0.53, 0.96, -0.30), Vector3(0.20, 0.12, 0.18), paint, 0.55)
	for vent in range(4):
		_add_car_panel(car, Vector3(-0.31 + vent * 0.205, 0.93, -car_length * 0.29), Vector3(0.075, 0.02, 0.38), dark_trim, 0.62)
	# Body kits are applied per vehicle and saved per player-owned car.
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


	# Functional-looking exterior details shared by every vehicle class.
	# Door handles are added outside the class-specific styling so sports cars get them too.
	for side in [-1.0, 1.0]:
		for door_z in [-cabin_length * 0.22, cabin_length * 0.30]:
			_add_car_panel(car, Vector3(side * (cabin_width * 0.51 + 0.018), 0.91, door_z), Vector3(0.035, 0.045, 0.19), Color(0.16, 0.18, 0.20), 0.82)
		# Mirror glass inset and small indicator strip.
		_add_car_panel(car, Vector3(side * (car_width * 0.535 + 0.012), 1.02, -0.30), Vector3(0.018, 0.065, 0.115), Color(0.12, 0.19, 0.23), 0.72)
		_add_car_panel(car, Vector3(side * (car_width * 0.505), 0.88, -0.30), Vector3(0.12, 0.025, 0.07), Color(0.82, 0.84, 0.86), 0.35, true)
	# A visible blocky engine assembly sits beneath the front hood (negative Z).
	var engine_block := MeshInstance3D.new()
	var engine_block_mesh := BoxMesh.new()
	engine_block_mesh.size = Vector3(car_width * 0.43, 0.31, minf(1.05, car_length * 0.25))
	engine_block.mesh = engine_block_mesh
	engine_block.position = Vector3(0, 0.76, -car_length * 0.285)
	engine_block.material_override = _make_simple_material(Color(0.17, 0.19, 0.21), 0.72)
	engine_block.name = "EngineBlock"
	car.add_child(engine_block)
	var engine_head := MeshInstance3D.new()
	var engine_head_mesh := BoxMesh.new()
	engine_head_mesh.size = Vector3(car_width * 0.30, 0.12, minf(0.72, car_length * 0.18))
	engine_head.mesh = engine_head_mesh
	engine_head.position = engine_block.position + Vector3(0, 0.205, 0)
	engine_head.material_override = _make_simple_material(Color(0.34, 0.37, 0.40), 0.84)
	engine_head.name = "EngineHead"
	car.add_child(engine_head)
	# Intake cover and paired cylinder-bank details make the engine recognizable.
	var engine_cover := MeshInstance3D.new()
	var engine_cover_mesh := BoxMesh.new()
	engine_cover_mesh.size = Vector3(car_width * 0.22, 0.055, minf(0.48, car_length * 0.13))
	engine_cover.mesh = engine_cover_mesh
	engine_cover.position = engine_head.position + Vector3(0, 0.087, 0)
	engine_cover.material_override = _make_simple_material(Color(0.055, 0.065, 0.075), 0.58)
	engine_cover.name = "EngineCover"
	car.add_child(engine_cover)
	for engine_side in [-1.0, 1.0]:
		var bank := MeshInstance3D.new()
		var bank_mesh := BoxMesh.new()
		bank_mesh.size = Vector3(car_width * 0.075, 0.09, minf(0.62, car_length * 0.16))
		bank.mesh = bank_mesh
		bank.position = engine_block.position + Vector3(engine_side * car_width * 0.15, 0.13, 0)
		bank.material_override = _make_simple_material(Color(0.42, 0.44, 0.46), 0.88)
		bank.name = "EngineCylinderBank"
		car.add_child(bank)
	# Rear trunk lid seam, latch and plate recess.
	_add_car_panel(car, Vector3(0, 0.895, car_length * 0.385), Vector3(car_width * 0.66, 0.018, 0.025), Color(0.075, 0.082, 0.09), 0.58)
	_add_car_panel(car, Vector3(0, 0.72, car_length * 0.505), Vector3(0.32, 0.10, 0.025), Color(0.12, 0.14, 0.16), 0.72)
	# Reinforced front and rear bumper skins are deformable with the body.
	_add_car_panel(car, Vector3(0, 0.47, -car_length * 0.535), Vector3(car_width * 0.90, 0.15, 0.16), paint.darkened(0.12), 0.52)
	_add_car_panel(car, Vector3(0, 0.47, car_length * 0.535), Vector3(car_width * 0.90, 0.15, 0.16), paint.darkened(0.12), 0.52)

	_add_car_panel(car, Vector3(0, 0.44, -car_length * 0.51), Vector3(car_width + 0.18, 0.16, 0.20), Color(0.16, 0.18, 0.20), 0.82)
	_add_car_panel(car, Vector3(0, 0.44, car_length * 0.51), Vector3(car_width + 0.18, 0.16, 0.20), Color(0.16, 0.18, 0.20), 0.82)
	var engine_audio := AudioStreamPlayer3D.new()
	engine_audio.name = "EngineAudio"
	engine_audio.stream = engine_stream
	engine_audio.unit_size = 8.0
	engine_audio.max_distance = 75.0
	engine_audio.volume_db = -24.0
	car.add_child(engine_audio)
	engine_audio.play()
	car.set_meta("engine_audio", engine_audio)
	# The custom BMW uses the exported GLB for its exterior while retaining this
	# vehicle body's existing physics, collision zones, engine and controls.
	if profile_index == 0:
		var bmw_scene := load("res://assets/cars/custom_bmw.glb") as PackedScene
		var imported_model_usable := false
		if bmw_scene != null:
			var bmw_model := bmw_scene.instantiate() as Node3D
			if bmw_model != null:
				bmw_model.name = "CustomBMWVisual"
				car.add_child(bmw_model)
				imported_model_usable = _fit_imported_car_model(bmw_model, car_length, car_width)
				if imported_model_usable:
					car.set_meta("custom_model", bmw_model)
					_generate_bmw_structure_from_model(car, bmw_model)
					# The imported BMW already contains its own wheels and exterior.
					# Hide the old procedural shell, interior and wheel assemblies.
					for visual in car.get_children():
						# Never hide the imported model root, even if a future GLB
						# export makes that root itself a MeshInstance3D.
						if visual is MeshInstance3D and visual != bmw_model:
							visual.visible = false
					# The Blender source may carry hidden flags on parent empties or
					# mesh nodes. The vehicle-only GLB should render as one hierarchy.
					var visibility_stack: Array[Node] = [bmw_model]
					while not visibility_stack.is_empty():
						var model_node: Node = visibility_stack.pop_back()
						if model_node is Node3D:
							(model_node as Node3D).visible = true
						for model_child in model_node.get_children():
							visibility_stack.append(model_child)
					for wheel_pivot in car.get_meta("wheel_pivots", []):
						if wheel_pivot is Node3D:
							wheel_pivot.visible = false
					car.set_meta("custom_wheels_disabled", true)
					_darken_bmw_wheels(bmw_model)
					var hidden_wipers := _hide_bmw_wiper(bmw_model)
					car.set_meta("bmw_hidden_wipers", hidden_wipers)
					var glass_count := _configure_bmw_glass(bmw_model)
					car.set_meta("bmw_transparent_glass_surfaces", glass_count)
					_add_bmw_interior(car, cabin_width, cabin_length)
				else:
					bmw_model.queue_free()
		if not imported_model_usable:
			push_warning("Custom BMW GLB is missing usable 3D body geometry. Keeping the complete DriveMaster body visible instead.")
	elif profile_index == 1:
		var gt3_scene := load("res://assets/cars/bmw_m4_gt3.glb") as PackedScene
		var gt3_model_usable := false
		if gt3_scene != null:
			var gt3_model := gt3_scene.instantiate() as Node3D
			if gt3_model != null:
				gt3_model.name = "BMWM4GT3Visual"
				car.add_child(gt3_model)
				gt3_model_usable = _fit_imported_car_model(gt3_model, car_length, car_width)
				if gt3_model_usable:
					car.set_meta("custom_model", gt3_model)
					car.set_meta("gt3_model", true)
					_generate_bmw_structure_from_model(car, gt3_model, 80)
					# The GT3 GLB includes its own body, cockpit and wheel assemblies.
					# Keep DriveMaster's chassis/physics but hide duplicate procedural visuals.
					for visual in car.get_children():
						if visual is MeshInstance3D and visual != gt3_model:
							visual.visible = false
					var visibility_stack: Array[Node] = [gt3_model]
					while not visibility_stack.is_empty():
						var model_node: Node = visibility_stack.pop_back()
						if model_node is Node3D:
							(model_node as Node3D).visible = true
						for model_child in model_node.get_children():
							visibility_stack.append(model_child)
					for wheel_pivot in car.get_meta("wheel_pivots", []):
						if wheel_pivot is Node3D:
							wheel_pivot.visible = false
					car.set_meta("custom_wheels_disabled", true)
					var glass_count := _configure_imported_car_glass(gt3_model)
					car.set_meta("gt3_transparent_glass_surfaces", glass_count)
				else:
					gt3_model.queue_free()
		if not gt3_model_usable:
			push_warning("BMW M4 GT3 GLB is missing or has no usable vehicle geometry. Keeping the DriveMaster fallback body visible.")
	elif profile_index == 2:
		var ssc_scene := load("res://assets/cars/ssc_ultimate_aero_tt.glb") as PackedScene
		var ssc_model_usable := false
		if ssc_scene != null:
			var ssc_model := ssc_scene.instantiate() as Node3D
			if ssc_model != null:
				ssc_model.name = "SSCUltimateAeroTTVisual"
				car.add_child(ssc_model)
				ssc_model_usable = _fit_imported_car_model(ssc_model, car_length, car_width)
				if ssc_model_usable:
					car.set_meta("custom_model", ssc_model)
					car.set_meta("ssc_model", true)
					_generate_bmw_structure_from_model(car, ssc_model, 80)
					for visual in car.get_children():
						if visual is MeshInstance3D and visual != ssc_model:
							visual.visible = false
					var visibility_stack: Array[Node] = [ssc_model]
					while not visibility_stack.is_empty():
						var model_node: Node = visibility_stack.pop_back()
						if model_node is Node3D:
							(model_node as Node3D).visible = true
						for model_child in model_node.get_children():
							visibility_stack.append(model_child)
					for wheel_pivot in car.get_meta("wheel_pivots", []):
						if wheel_pivot is Node3D:
							wheel_pivot.visible = false
					car.set_meta("custom_wheels_disabled", true)
					var glass_count := _configure_imported_car_glass(ssc_model)
					car.set_meta("ssc_transparent_glass_surfaces", glass_count)
				else:
					ssc_model.queue_free()
		if not ssc_model_usable:
			push_warning("SSC Ultimate Aero TT GLB is missing or has no usable vehicle geometry. Keeping the DriveMaster fallback body visible.")
	_apply_vehicle_world_scale(car)
	car.body_entered.connect(_on_car_collision.bind(car))
	return car


func _build_garage_preview_visual(car: RigidBody3D, profile_index: int, car_length: float, car_width: float, cabin_width: float, cabin_length: float) -> void:
	var asset_path := "res://assets/cars/custom_bmw.glb"
	if profile_index == 1:
		asset_path = "res://assets/cars/bmw_m4_gt3.glb"
	elif profile_index == 2:
		asset_path = "res://assets/cars/ssc_ultimate_aero_tt.glb"
	var packed := load(asset_path) as PackedScene
	if packed == null:
		var fallback := MeshInstance3D.new()
		var fallback_mesh := BoxMesh.new()
		fallback_mesh.size = Vector3(car_width, 1.1, car_length)
		fallback.mesh = fallback_mesh
		var fallback_material := StandardMaterial3D.new()
		fallback_material.albedo_color = Color(0.25, 0.29, 0.34)
		fallback.material_override = fallback_material
		car.add_child(fallback)
		push_warning("Garage preview asset missing: " + asset_path)
		return
	var model := packed.instantiate() as Node3D
	if model == null:
		push_warning("Garage preview asset could not be instantiated: " + asset_path)
		return
	model.name = "GaragePreviewModel"
	car.add_child(model)
	if not _fit_imported_car_model(model, car_length, car_width):
		model.queue_free()
		push_warning("Garage preview asset has no usable vehicle geometry: " + asset_path)
		return
	var stack: Array[Node] = [model]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is Node3D:
			(node as Node3D).visible = true
		if node is GeometryInstance3D:
			(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for child in node.get_children():
			stack.append(child)
	if profile_index == 0:
		_darken_bmw_wheels(model)
		_hide_bmw_wiper(model)
		_configure_bmw_glass(model)
		_add_bmw_interior(car, cabin_width, cabin_length)
	else:
		_configure_imported_car_glass(model)


func _darken_bmw_wheels(model_root: Node3D) -> int:
	var changed := 0
	var stack: Array[Node] = [model_root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child in node.get_children(): stack.append(child)
		if not (node is MeshInstance3D): continue
		var mesh_node := node as MeshInstance3D
		if mesh_node.mesh == null: continue
		var label := str(mesh_node.name).to_lower()
		var wheel_match := label.contains("wheel") or label.contains("rim") or label.contains("alloy") or label.contains("tire") or label.contains("tyre")
		for surface_index in range(mesh_node.mesh.get_surface_count()):
			var candidate_material := mesh_node.get_active_material(surface_index)
			if candidate_material != null:
				var material_label := candidate_material.resource_name.to_lower()
				wheel_match = wheel_match or material_label.contains("rim") or material_label.contains("wheel") or material_label.contains("tire") or material_label.contains("tyre")
		if not wheel_match: continue
		for surface_index in range(mesh_node.mesh.get_surface_count()):
			var source := mesh_node.get_active_material(surface_index)
			if source == null: continue
			var dark_mat := source.duplicate() as StandardMaterial3D
			if dark_mat == null:
				dark_mat = StandardMaterial3D.new()
			dark_mat.albedo_color = Color(0.025, 0.028, 0.032)
			dark_mat.metallic = 0.62
			dark_mat.roughness = 0.42
			mesh_node.set_surface_override_material(surface_index, dark_mat)
			changed += 1
	print("BMW wheel/rim dark surfaces configured: ", changed)
	return changed

func _hide_bmw_wiper(model_root: Node3D) -> int:
	# The green obstruction is a separate Blender mesh, not the glass.
	# Hide only the explicitly named wiper object; do not touch body panels.
	var hidden := 0
	var stack: Array[Node] = [model_root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child in node.get_children():
			stack.append(child)
		if node is MeshInstance3D and str(node.name).to_lower() == "wiper":
			(node as MeshInstance3D).visible = false
			hidden += 1
	print("BMW separate wiper obstruction hidden: ", hidden)
	return hidden


func _configure_bmw_glass(model_root: Node3D) -> int:
	# The actual windows use the transmission material "Two light gains darker".
	# "Glass.001" belongs to the front light lenses, so leave those untouched.
	var configured := 0
	var stack: Array[Node] = [model_root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child in node.get_children():
			stack.append(child)
		if not (node is MeshInstance3D):
			continue
		var mesh_node := node as MeshInstance3D
		if mesh_node.mesh == null:
			continue
		for surface_index in range(mesh_node.mesh.get_surface_count()):
			var source_material := mesh_node.get_active_material(surface_index)
			if source_material == null:
				continue
			var material_name := source_material.resource_name.to_lower()
			if not material_name.contains("two light gains darker") and not material_name.contains("window"):
				continue
			var glass := StandardMaterial3D.new()
			glass.resource_name = "DriveMaster transparent BMW windows"
			glass.albedo_color = Color(0.78, 0.89, 0.96, 0.12)
			glass.albedo_texture = null
			glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			glass.roughness = 0.08
			glass.metallic = 0.0
			glass.cull_mode = BaseMaterial3D.CULL_DISABLED
			glass.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			mesh_node.set_surface_override_material(surface_index, glass)
			print("BMW transparent window surface: ", mesh_node.name, " material=", material_name)
			configured += 1
	model_root.set_meta("transparent_glass_surfaces", configured)
	print("BMW actual window surfaces configured transparent: ", configured)
	return configured


func _add_bmw_interior(car: RigidBody3D, cabin_width: float, cabin_length: float) -> void:
	# Build the missing cockpit inside the existing fitted BMW. This is separate
	# from the hidden generic interior, so it remains visible through the glass.
	var interior := Node3D.new()
	interior.name = "BMWInterior"
	car.add_child(interior)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.025, 0.031, 0.039)
	dark.roughness = 0.78
	var leather := StandardMaterial3D.new()
	leather.albedo_color = Color(0.055, 0.061, 0.069)
	leather.roughness = 0.88
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color(0.12, 0.14, 0.16)
	trim.metallic = 0.48
	trim.roughness = 0.42

	var dashboard := MeshInstance3D.new()
	var dashboard_mesh := BoxMesh.new()
	dashboard_mesh.size = Vector3(cabin_width * 0.94, 0.17, 0.36)
	dashboard.mesh = dashboard_mesh
	dashboard.position = Vector3(0, 0.99, -cabin_length * 0.39)
	dashboard.material_override = dark
	interior.add_child(dashboard)


	for seat_x in [-cabin_width * 0.27, cabin_width * 0.27]:
		var seat_base := MeshInstance3D.new()
		var base_mesh := BoxMesh.new()
		base_mesh.size = Vector3(0.43, 0.18, 0.48)
		seat_base.mesh = base_mesh
		seat_base.position = Vector3(seat_x, 0.73, cabin_length * 0.18)
		seat_base.material_override = leather
		interior.add_child(seat_base)
		var seat_back := MeshInstance3D.new()
		var back_mesh := BoxMesh.new()
		back_mesh.size = Vector3(0.43, 0.56, 0.17)
		seat_back.mesh = back_mesh
		seat_back.position = Vector3(seat_x, 1.02, cabin_length * 0.34)
		seat_back.rotation.x = -0.10
		seat_back.material_override = leather
		interior.add_child(seat_back)
		var headrest := MeshInstance3D.new()
		var headrest_mesh := BoxMesh.new()
		headrest_mesh.size = Vector3(0.29, 0.19, 0.14)
		headrest.mesh = headrest_mesh
		headrest.position = Vector3(seat_x, 1.34, cabin_length * 0.35)
		headrest.material_override = leather
		interior.add_child(headrest)

	var steering_wheel := MeshInstance3D.new()
	var steering_ring := TorusMesh.new()
	steering_ring.inner_radius = 0.145
	steering_ring.outer_radius = 0.185
	steering_wheel.name = "SteeringWheel"
	steering_wheel.mesh = steering_ring
	steering_wheel.position = Vector3(-cabin_width * 0.25, 1.02, -cabin_length * 0.22)
	# TorusMesh is already in the vertical XY plane, facing the driver.
	steering_wheel.material_override = dark
	interior.add_child(steering_wheel)

	var steering_hub := MeshInstance3D.new()
	var hub_mesh := CylinderMesh.new()
	hub_mesh.top_radius = 0.055
	hub_mesh.bottom_radius = 0.055
	hub_mesh.height = 0.075
	steering_hub.name = "SteeringWheelHub"
	steering_hub.mesh = hub_mesh
	steering_hub.position = steering_wheel.position + Vector3(0, 0, -0.015)
	steering_hub.rotation_degrees.x = 90.0
	steering_hub.material_override = trim
	interior.add_child(steering_hub)
	for spoke_index in range(3):
		var spoke := MeshInstance3D.new()
		var spoke_mesh := BoxMesh.new()
		spoke_mesh.size = Vector3(0.035, 0.17, 0.035)
		spoke.mesh = spoke_mesh
		spoke.position = steering_wheel.position + Vector3(0, 0, -0.012)
		spoke.rotation.z = TAU * float(spoke_index) / 3.0
		spoke.material_override = trim
		interior.add_child(spoke)

	# Three metal pedals plus a separate clutch on the far left.
	for pedal_index in range(3):
		var pedal := MeshInstance3D.new()
		var pedal_mesh := BoxMesh.new()
		pedal_mesh.size = Vector3(0.105, 0.13, 0.045)
		pedal.mesh = pedal_mesh
		pedal.position = Vector3(-cabin_width * 0.25 + (pedal_index - 1) * 0.16, 0.59, 0.40)
		pedal.rotation.x = -0.22
		pedal.material_override = trim
		pedal.name = "ClutchPedal" if pedal_index == 0 else ("BrakePedal" if pedal_index == 1 else "ThrottlePedal")
		interior.add_child(pedal)
	car.set_meta("bmw_interior_added", true)

func _fit_imported_car_model(model_root: Node3D, target_length: float, target_width: float) -> bool:
	# Measure only vehicle-sized meshes. Some source scenes include a huge
	# ground plane (for example 200x200 units) which must never affect car fit.
	var bounds := AABB()
	var has_bounds := false
	var mesh_count := 0
	var skipped_oversized := 0
	var inverse_root := model_root.global_transform.affine_inverse()
	var max_vehicle_mesh_extent := maxf(target_length * 2.5, target_width * 6.0)
	var stack: Array[Node] = [model_root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child in node.get_children():
			stack.append(child)
		if node is MeshInstance3D and node.mesh != null:
			var mesh_node := node as MeshInstance3D
			var mesh_bounds := mesh_node.mesh.get_aabb()
			var to_root := inverse_root * mesh_node.global_transform
			var mesh_root_bounds := AABB()
			var has_mesh_bounds := false
			for x in [mesh_bounds.position.x, mesh_bounds.end.x]:
				for y in [mesh_bounds.position.y, mesh_bounds.end.y]:
					for z in [mesh_bounds.position.z, mesh_bounds.end.z]:
						var point := to_root * Vector3(x, y, z)
						if not has_mesh_bounds:
							mesh_root_bounds = AABB(point, Vector3.ZERO)
							has_mesh_bounds = true
						else:
							mesh_root_bounds = mesh_root_bounds.expand(point)
			if not has_mesh_bounds:
				continue
			var mesh_extent := maxf(mesh_root_bounds.size.x, maxf(mesh_root_bounds.size.y, mesh_root_bounds.size.z))
			if mesh_extent > max_vehicle_mesh_extent:
				skipped_oversized += 1
				print("Skipping oversized non-vehicle mesh: ", mesh_node.name, " bounds=", mesh_root_bounds.size)
				continue
			mesh_count += 1
			for x in [mesh_root_bounds.position.x, mesh_root_bounds.end.x]:
				for y in [mesh_root_bounds.position.y, mesh_root_bounds.end.y]:
					for z in [mesh_root_bounds.position.z, mesh_root_bounds.end.z]:
						var point := Vector3(x, y, z)
						if not has_bounds:
							bounds = AABB(point, Vector3.ZERO)
							has_bounds = true
						else:
							bounds = bounds.expand(point)
	if not has_bounds or bounds.size.length_squared() < 0.0001:
		push_warning("Custom BMW GLB contains no measurable vehicle-sized mesh geometry.")
		return false

	# Determine source axes from the filtered vehicle geometry, not scene props.
	var dimensions := [bounds.size.x, bounds.size.y, bounds.size.z]
	var length_axis := 0
	for axis_index in range(1, 3):
		if float(dimensions[axis_index]) > float(dimensions[length_axis]):
			length_axis = axis_index
	var height_axis := -1
	for axis_index in range(3):
		if axis_index == length_axis:
			continue
		if height_axis < 0 or float(dimensions[axis_index]) < float(dimensions[height_axis]):
			height_axis = axis_index
	var width_axis := 3 - length_axis - height_axis

	# Map the BMW's source front (+Z) to DriveMaster's forward (-Z), with
	# the shortest axis upright and the remaining axis across the car.
	var target_axes: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	target_axes[width_axis] = Vector3.RIGHT
	target_axes[height_axis] = Vector3.UP
	target_axes[length_axis] = Vector3(0.0, 0.0, -1.0)
	var alignment := Basis(target_axes[0], target_axes[1], target_axes[2])
	if alignment.determinant() < 0.0:
		target_axes[width_axis] = -target_axes[width_axis]
		alignment = Basis(target_axes[0], target_axes[1], target_axes[2])

	var aligned_bounds := AABB()
	var has_aligned_bounds := false
	for x in [bounds.position.x, bounds.end.x]:
		for y in [bounds.position.y, bounds.end.y]:
			for z in [bounds.position.z, bounds.end.z]:
				var point := alignment * Vector3(x, y, z)
				if not has_aligned_bounds:
					aligned_bounds = AABB(point, Vector3.ZERO)
					has_aligned_bounds = true
				else:
					aligned_bounds = aligned_bounds.expand(point)

	# Imported assets may use centimeters or a tiny scene-unit scale. Fit
	# them first, then validate the resulting vehicle dimensions in meters.
	var scale_factor := minf(target_length / maxf(aligned_bounds.size.z, 0.001), target_width / maxf(aligned_bounds.size.x, 0.001))
	var fitted_size := aligned_bounds.size * scale_factor
	var minimum_body_height := maxf(target_width * 0.20, target_length * 0.06)
	if mesh_count == 0 or fitted_size.x < 0.10 or fitted_size.z < 0.10 or fitted_size.y < minimum_body_height:
		push_warning("Custom vehicle geometry is too flat or incomplete after fitting. Bounds: %s fitted: %s" % [str(aligned_bounds.size), str(fitted_size)])
		return false

	var fitted_transform := model_root.transform
	fitted_transform.basis = alignment
	model_root.transform = fitted_transform
	model_root.scale = Vector3.ONE * scale_factor
	model_root.position = Vector3(
		-aligned_bounds.get_center().x * scale_factor,
		0.10 - aligned_bounds.position.y * scale_factor,
		-aligned_bounds.get_center().z * scale_factor
	)
	print("Custom BMW fit: meshes=", mesh_count, " skipped_oversized=", skipped_oversized, " source_bounds=", bounds.size, " aligned_bounds=", aligned_bounds.size, " axes(length/height/width)=", [length_axis, height_axis, width_axis], " scale=", scale_factor)
	return true


func _configure_imported_car_glass(model_root: Node3D) -> int:
	# The GT3 asset labels its window material GLASS. Only replace glass/window
	# surfaces; keep BODY, TIRE, WHEEL and cockpit materials/textures untouched.
	var configured := 0
	var stack: Array[Node] = [model_root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child in node.get_children():
			stack.append(child)
		if not (node is MeshInstance3D):
			continue
		var mesh_node := node as MeshInstance3D
		if mesh_node.mesh == null:
			continue
		for surface_index in range(mesh_node.mesh.get_surface_count()):
			var source_material := mesh_node.get_active_material(surface_index)
			if source_material == null:
				continue
			var material_name := source_material.resource_name.to_lower()
			var node_name := str(mesh_node.name).to_lower()
			if not (material_name.contains("glass") or material_name.contains("window") or node_name.contains("window") or node_name.contains("windshield")):
				continue
			var glass := StandardMaterial3D.new()
			glass.resource_name = "DriveMaster transparent GT3 glass"
			glass.albedo_color = Color(0.78, 0.89, 0.96, 0.20)
			glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			glass.roughness = 0.12
			glass.cull_mode = BaseMaterial3D.CULL_DISABLED
			glass.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			mesh_node.set_surface_override_material(surface_index, glass)
			configured += 1
	model_root.set_meta("transparent_glass_surfaces", configured)
	print("BMW M4 GT3 transparent glass surfaces configured: ", configured)
	return configured


func _create_body_shell(width: float, length: float) -> ArrayMesh:
	# Chunky cartoon body with a few broad flat sections and clean static geometry.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var longitudinal := 18
	# Each generated ring contains exactly eight vertices.
	var perimeter := 8
	var rings: Array[PackedVector3Array] = []
	for slice in range(longitudinal + 1):
		var t := float(slice) / float(longitudinal)
		var z := lerpf(-length * 0.5, length * 0.5, t)
		var half := width * 0.5 * (0.94 + 0.06 * sin(PI * t))
		rings.append(PackedVector3Array([
			Vector3(-half * 0.88, 0.43, z), Vector3(half * 0.88, 0.43, z),
			Vector3(half, 0.55, z), Vector3(half, 0.77, z),
			Vector3(half * 0.88, 0.86, z), Vector3(-half * 0.88, 0.86, z),
			Vector3(-half, 0.77, z), Vector3(-half, 0.55, z)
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
	part.set_meta("rest_position", at)
	part.set_meta("rest_scale", dimensions)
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

func _toggle_player_headlights() -> void:
	if not is_instance_valid(player):
		return
	headlights_enabled = not headlights_enabled
	var lamps: Variant = player.get_meta("headlight_nodes", [])
	if lamps is Array:
		for lamp in lamps:
			if is_instance_valid(lamp):
				lamp.visible = headlights_enabled
	if is_instance_valid(headlight_button):
		headlight_button.text = "LIGHTS  ·  ON" if headlights_enabled else "LIGHTS  ·  OFF"

func _animate_car_visuals(delta: float) -> void:
	var cars: Array[RigidBody3D] = []
	if is_instance_valid(player):
		cars.append(player)
	for rival in opponents:
		if is_instance_valid(rival):
			cars.append(rival)
	for car in cars:
		var forward := -car.global_transform.basis.z
		var speed := car.linear_velocity.dot(forward)
		var engine_audio := car.get_meta("engine_audio") as AudioStreamPlayer3D
		if is_instance_valid(engine_audio):
			engine_audio.pitch_scale = clampf(0.72 + absf(speed) / 42.0, 0.72, 1.85)
			engine_audio.volume_db = -27.0 + clampf(absf(speed) / 34.0, 0.0, 1.0) * 13.0
		var spin := float(car.get_meta("wheel_spin", 0.0)) + speed / 0.39 * delta
		car.set_meta("wheel_spin", spin)
		var wheel_pivots: Variant = car.get_meta("wheel_pivots", [])
		var wheel_spinners: Variant = car.get_meta("wheel_spinners", [])
		var steer_amount := 0.0
		if car == player:
			steer_amount = steer_axis
			if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
				steer_amount -= 1.0
			if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
				steer_amount += 1.0
		else:
			steer_amount = clampf(-car.angular_velocity.y * 0.18, -0.42, 0.42)
		steer_amount = clampf(steer_amount, -1.0, 1.0)
		for wheel_index in range(mini(wheel_pivots.size(), wheel_spinners.size())):
			var pivot := wheel_pivots[wheel_index] as Node3D
			var spinner := wheel_spinners[wheel_index] as Node3D
			if is_instance_valid(pivot) and is_instance_valid(spinner):
				pivot.rotation.y = steer_amount * 0.34 if pivot.position.z < 0.0 else 0.0
				spinner.rotation.x = spin
		var steering_visual := car.get_meta("steering_wheel_visual") as Node3D
		if is_instance_valid(steering_visual):
			steering_visual.rotation.z = -steer_amount * 0.58
		var pedals: Variant = car.get_meta("pedal_visuals", [])
		if pedals is Array and pedals.size() == 3:
			var throttle_active := touch_accel or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
			var brake_active := touch_reverse or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
			for pedal_index in range(3):
				var pedal := pedals[pedal_index] as Node3D
				if is_instance_valid(pedal):
					var pressed := throttle_active if pedal_index == 2 else (brake_active if pedal_index == 0 else false)
					pedal.rotation.x = move_toward(pedal.rotation.x, -0.48 if pressed else -0.22, delta * 4.0)

func _build_player() -> void:
	var profile: Dictionary = CAR_CATALOG[selected_car_index]
	var spawn_position := free_drive_spawn_position if current_mode == "FREE DRIVE" else Vector3(0, 1.5, 20)
	player = _make_car("Player", _get_car_paint(selected_car_index), spawn_position, true, selected_car_index)
	if current_mode == "FREE DRIVE":
		player.rotation.y = free_drive_spawn_yaw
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
	if not is_instance_valid(player):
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
	var desired_yaw_rate := -steer * travel_direction * handling * speed_factor
	player.angular_velocity.y = move_toward(player.angular_velocity.y, desired_yaw_rate, STEER_ACCEL * delta)
	var max_speed := float(player.get_meta("top_speed", MAX_SPEED))
	if speed > max_speed:
		player.linear_velocity -= forward * (speed - max_speed)
	if speed < -11.0:
		player.linear_velocity -= forward * (speed + 11.0)
	if player.global_position.y < -8:
		player.global_position = free_drive_spawn_position if current_mode == "FREE DRIVE" else Vector3(0, 2, 18)
		player.rotation.y = free_drive_spawn_yaw if current_mode == "FREE DRIVE" else 0.0
		player.linear_velocity = Vector3.ZERO
		player.angular_velocity = Vector3.ZERO

func _drive_ai(car: RigidBody3D, delta: float) -> void:
	if not is_instance_valid(player):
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
	var avoidance := _ai_raycast_avoidance(car)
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
	car.apply_central_force(-car.global_transform.basis.z * car.mass * float(car.get_meta("acceleration", 22.0)) * throttle)
	if speed > top_speed:
		car.linear_velocity = car.linear_velocity.normalized() * top_speed
	if car.global_position.y < -8:
		car.global_position = Vector3(randf_range(-18, 18), 2, randf_range(-18, 18))
		car.linear_velocity = Vector3.ZERO
		car.angular_velocity = Vector3.ZERO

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
	game_camera = Camera3D.new()
	game_camera.position = Vector3(0, 7, 12)
	game_camera.rotation_degrees = Vector3(-18, 0, 0)
	game_camera.current = true
	game_camera.fov = 72
	camera_rig.add_child(game_camera)

func _toggle_camera_view() -> void:
	_set_camera_view_mode((camera_view_mode + 1) % CAMERA_VIEW_NAMES.size())

func _set_camera_view_mode(mode: int) -> void:
	camera_view_mode = clampi(mode, 0, CAMERA_VIEW_NAMES.size() - 1)
	cockpit_view = camera_view_mode == 2
	if is_instance_valid(view_button):
		view_button.text = "VIEW  ·  " + str(CAMERA_VIEW_NAMES[camera_view_mode])
	for i in range(camera_mode_buttons.size()):
		var mode_button := camera_mode_buttons[i]
		if is_instance_valid(mode_button):
			mode_button.set_pressed_no_signal(i == camera_view_mode)
	if is_instance_valid(cockpit_height_panel):
		cockpit_height_panel.visible = true

func _set_cockpit_camera_height(value: float) -> void:
	cockpit_camera_height = clampf(value, 0.28, 0.58)
	if is_instance_valid(cockpit_height_slider) and not is_equal_approx(cockpit_height_slider.value, cockpit_camera_height):
		cockpit_height_slider.set_value_no_signal(cockpit_camera_height)
	if is_instance_valid(cockpit_height_label):
		cockpit_height_label.text = "COCKPIT HEIGHT  ·  %.2f" % cockpit_camera_height

func _adjust_cockpit_camera_height(amount: float) -> void:
	_set_cockpit_camera_height(cockpit_camera_height + amount)

func _update_camera(delta: float) -> void:
	if camera_view_mode == 2:
		camera_rig.global_position = player.global_position
		camera_rig.global_rotation = player.global_rotation
		# Driver-eye view, positioned just behind the steering wheel.
		game_camera.position = Vector3(-0.17 * VEHICLE_VISUAL_SCALE, cockpit_camera_height, 0.045 * VEHICLE_VISUAL_SCALE)
		game_camera.rotation_degrees = Vector3(-2.0, camera_orbit_yaw, 0)
		game_camera.fov = 82
	elif camera_view_mode == 1:
		camera_rig.global_position = player.global_position
		camera_rig.global_rotation = player.global_rotation
		# Hood view: low and forward, with the road visible over the bonnet.
		game_camera.position = Vector3(0.0, cockpit_camera_height, -0.48)
		game_camera.rotation_degrees = Vector3(-4.0, camera_orbit_yaw, 0)
		game_camera.fov = 78
	else:
		var yaw_radians := deg_to_rad(camera_orbit_yaw)
		var pitch_radians := deg_to_rad(camera_orbit_pitch)
		var distance := 11.5
		var horizontal := cos(pitch_radians) * distance
		var offset := Vector3(sin(yaw_radians) * horizontal, sin(pitch_radians) * distance + 1.8, cos(yaw_radians) * horizontal)
		var desired := player.global_position + offset
		camera_rig.global_position = camera_rig.global_position.lerp(desired, 1.0 - exp(-5.0 * delta))
		camera_rig.look_at(player.global_position + Vector3(0, 0.85, 0), Vector3.UP)
		game_camera.position = Vector3.ZERO
		game_camera.fov = 72

func _count_live_opponents() -> int:
	var active := 0
	for rival in opponents:
		if is_instance_valid(rival):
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
	panel.color = Color(0.012, 0.022, 0.028, 0.88)
	panel.position = Vector2(18, 18)
	panel.size = Vector2(310, 126)
	layer.add_child(panel)
	var accent := ColorRect.new()
	accent.color = Color(0.25, 0.82, 0.56)
	accent.position = Vector2(18, 18)
	accent.size = Vector2(5, 126)
	layer.add_child(accent)

	hud = Label.new()
	hud.position = Vector2(32, 22)
	hud.add_theme_font_size_override("font_size", 22)
	hud.text = current_mode
	layer.add_child(hud)
	speed_label = Label.new()
	speed_label.position = Vector2(32, 53)
	speed_label.add_theme_font_size_override("font_size", 20)
	layer.add_child(speed_label)
	count_label = Label.new()
	count_label.position = Vector2(32, 81)
	count_label.add_theme_font_size_override("font_size", 16)
	layer.add_child(count_label)
	if current_mode == "FREE DRIVE":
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
	var reverse_pedal := _add_pedal(layer, "REVERSE", "▼", Vector2(880, 555), Vector2(150, 135))
	reverse_pedal.button_down.connect(_set_touch_reverse.bind(true))
	reverse_pedal.button_up.connect(_set_touch_reverse.bind(false))
	var accelerate_pedal := _add_pedal(layer, "ACCELERATE", "▲", Vector2(1055, 535), Vector2(170, 155))
	accelerate_pedal.button_down.connect(_set_touch_accelerate.bind(true))
	accelerate_pedal.button_up.connect(_set_touch_accelerate.bind(false))
	headlight_button = Button.new()
	headlight_button.text = "LIGHTS  ·  ON" if headlights_enabled else "LIGHTS  ·  OFF"
	headlight_button.position = Vector2(325, 22)
	headlight_button.size = Vector2(150, 44)
	headlight_button.pressed.connect(_toggle_player_headlights)
	layer.add_child(headlight_button)
	view_button = Button.new()
	view_button.text = "VIEW  ·  CHASE"
	view_button.position = Vector2(490, 22)
	view_button.size = Vector2(175, 44)
	view_button.pressed.connect(_toggle_camera_view)
	layer.add_child(view_button)
	camera_mode_buttons.clear()
	cockpit_height_panel = PanelContainer.new()
	cockpit_height_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	cockpit_height_panel.offset_left = -430.0
	cockpit_height_panel.offset_top = 68.0
	cockpit_height_panel.offset_right = -16.0
	cockpit_height_panel.offset_bottom = 270.0
	cockpit_height_panel.visible = true
	layer.add_child(cockpit_height_panel)
	var camera_settings_column := VBoxContainer.new()
	camera_settings_column.add_theme_constant_override("separation", 7)
	cockpit_height_panel.add_child(camera_settings_column)
	var camera_title := Label.new()
	camera_title.text = "CAMERA VIEW"
	camera_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	camera_title.add_theme_font_size_override("font_size", 18)
	camera_settings_column.add_child(camera_title)
	var camera_mode_row := HBoxContainer.new()
	camera_mode_row.add_theme_constant_override("separation", 6)
	camera_settings_column.add_child(camera_mode_row)
	for mode_index in range(CAMERA_VIEW_NAMES.size()):
		var mode_button := Button.new()
		mode_button.text = str(CAMERA_VIEW_NAMES[mode_index])
		mode_button.toggle_mode = true
		mode_button.custom_minimum_size = Vector2(116, 44)
		mode_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mode_button.pressed.connect(_set_camera_view_mode.bind(mode_index))
		camera_mode_buttons.append(mode_button)
		camera_mode_row.add_child(mode_button)
	cockpit_height_label = Label.new()
	cockpit_height_label.text = "CAMERA HEIGHT  ·  %.2f" % cockpit_camera_height
	cockpit_height_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cockpit_height_label.add_theme_font_size_override("font_size", 16)
	camera_settings_column.add_child(cockpit_height_label)
	var camera_height_row := HBoxContainer.new()
	camera_height_row.add_theme_constant_override("separation", 7)
	camera_settings_column.add_child(camera_height_row)
	var camera_lower_button := Button.new()
	camera_lower_button.text = "−"
	camera_lower_button.custom_minimum_size = Vector2(48, 46)
	camera_lower_button.add_theme_font_size_override("font_size", 27)
	camera_lower_button.pressed.connect(_adjust_cockpit_camera_height.bind(-0.025))
	camera_height_row.add_child(camera_lower_button)
	cockpit_height_slider = HSlider.new()
	cockpit_height_slider.custom_minimum_size = Vector2(180, 46)
	cockpit_height_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cockpit_height_slider.min_value = 0.28
	cockpit_height_slider.max_value = 0.58
	cockpit_height_slider.step = 0.01
	cockpit_height_slider.value = cockpit_camera_height
	cockpit_height_slider.value_changed.connect(_set_cockpit_camera_height)
	camera_height_row.add_child(cockpit_height_slider)
	var camera_raise_button := Button.new()
	camera_raise_button.text = "+"
	camera_raise_button.custom_minimum_size = Vector2(48, 46)
	camera_raise_button.add_theme_font_size_override("font_size", 27)
	camera_raise_button.pressed.connect(_adjust_cockpit_camera_height.bind(0.025))
	camera_height_row.add_child(camera_raise_button)
	_set_camera_view_mode(camera_view_mode)
	_apply_ui_theme(layer)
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

func _add_pedal(parent: CanvasLayer, caption: String, arrow: String, pos: Vector2, dimensions: Vector2) -> Button:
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
	return pedal

func _update_hud() -> void:
	var speed := int(absf(player.linear_velocity.dot(-player.global_transform.basis.z)) * 3.6)
	speed_label.text = "SPEED   %d km/h" % speed
	if current_mode == "RACE":
		count_label.text = "LAP   %d / %d   CHECKPOINT %d/%d" % [race_lap, race_total_laps, race_checkpoint + 1, race_points.size()]
	else:
		count_label.text = "ELIMINATED   %d / %d" % [derby_total_opponents - _count_live_opponents(), derby_total_opponents]
		_update_opponent_counter()
	hud.text = current_mode

func _make_simple_material(color: Color, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = 0.48
	return material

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
	part.set_meta("deformable", true)
	part.set_meta("rest_position", at)
	part.set_meta("rest_scale", part.scale)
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
	_apply_ui_theme(overlay)

func _restart_current_mode() -> void:
	var mode := current_mode
	_start_game(mode)

func _on_car_collision(other: Node, car: RigidBody3D) -> void:
	if not is_instance_valid(other) or not is_instance_valid(car):
		return
	var relative_velocity := car.linear_velocity
	if other is RigidBody3D and other != car:
		relative_velocity -= (other as RigidBody3D).linear_velocity
	var impact_speed := relative_velocity.length()
	if impact_speed < 1.0:
		return
	_play_crash_sound(car, impact_speed)
	# Preserve raw contact telemetry for the future Nexlang engine adapter.
	# Raw collision telemetry is queued for the future Nexlang engine adapter.
	var contacts: Array = car.get_meta("pending_crash_contacts", [])
	contacts.append({
		"relative_velocity": relative_velocity,
		"impact_speed": impact_speed,
		"other_id": other.get_instance_id(),
		"other_position": other.global_position,
		"timestamp": elapsed
	})
	if contacts.size() > 16:
		contacts.pop_front()
	car.set_meta("pending_crash_contacts", contacts)

