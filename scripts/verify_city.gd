extends SceneTree

func _initialize() -> void:
	call_deferred("_verify_city_asset")

func _verify_city_asset() -> void:
	var packed := load("res://assets/environment/city.glb") as PackedScene
	if packed == null:
		push_error("New York City GLB did not import as a PackedScene.")
		quit(1)
		return
	var root := packed.instantiate() as Node3D
	if root == null:
		push_error("New York City GLB root is not Node3D.")
		quit(1)
		return
	get_root().add_child(root)
	await process_frame
	var mesh_nodes := root.find_children("*", "MeshInstance3D", true, false)
	if mesh_nodes.is_empty():
		push_error("New York City model contains no mesh instances.")
		root.free()
		quit(1)
		return
	var combined := AABB()
	var found_mesh := false
	var collision_faces := 0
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
		collision_faces += mesh_instance.mesh.get_faces().size()
	if not found_mesh or combined.size.x <= 0.0 or combined.size.z <= 0.0:
		push_error("New York City model has no usable 3D mesh bounds.")
		root.free()
		quit(1)
		return
	if collision_faces < 3:
		push_error("New York City model has no usable triangle geometry for collision.")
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
	await process_frame
	print("NEW YORK CITY VERIFIED: mesh_instances=", mesh_nodes.size(), " bounds=", combined, " collision_vertices=", collision_faces, " animation_players=", animation_players.size(), " animations=", animation_count, " tracks=", animation_track_count)
	root.free()
	quit(0)
