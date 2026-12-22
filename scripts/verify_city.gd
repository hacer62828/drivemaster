extends SceneTree

func _initialize() -> void:
	call_deferred("_verify_city_asset")

func _verify_city_asset() -> void:
	var packed := load("res://assets/environment/city.glb") as PackedScene
	if packed == null:
		push_error("City Pack 5 GLB did not import as a PackedScene.")
		quit(1)
		return
	var root := packed.instantiate() as Node3D
	if root == null:
		push_error("City Pack 5 GLB root is not Node3D.")
		quit(1)
		return
	get_root().add_child(root)
	await process_frame
	var mesh_nodes := root.find_children("*", "MeshInstance3D", true, false)
	if mesh_nodes.size() < 40:
		push_error("City Pack 5 imported fewer than 40 mesh instances: %d" % mesh_nodes.size())
		root.free()
		quit(1)
		return
	var combined := AABB()
	var found_mesh := false
	var root_inverse := root.global_transform.affine_inverse()
	for item in mesh_nodes:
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
	if not found_mesh or combined.size.x <= 0.0 or combined.size.z <= 0.0:
		push_error("City Pack 5 has no usable 3D mesh bounds.")
		root.free()
		quit(1)
		return

	var animation_players := root.find_children("*", "AnimationPlayer", true, false)
	var animation_count := 0
	var animation_track_count := 0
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
			animation_count += 1
			animation_track_count += animation.get_track_count()
	if animation_count == 0:
		push_error("City Pack 5 imported no playable traffic animations.")
		root.free()
		quit(1)
		return
	await process_frame
	var playing_count := 0
	for item in animation_players:
		var animation_player := item as AnimationPlayer
		if animation_player != null and animation_player.is_playing():
			playing_count += 1
	if playing_count == 0:
		push_error("City Pack 5 animation players did not start playback.")
		root.free()
		quit(1)
		return

	print("CITY PACK 5 VERIFIED: mesh_instances=", mesh_nodes.size(), " bounds=", combined, " animation_players=", animation_players.size(), " animations=", animation_count, " tracks=", animation_track_count)
	root.free()
	quit(0)
