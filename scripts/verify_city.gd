extends SceneTree

func _initialize() -> void:
	call_deferred("_verify_city_asset")

func _verify_city_asset() -> void:
	var packed := load("res://assets/environment/city.glb") as PackedScene
	if packed == null:
		push_error("City GLB did not import as a PackedScene.")
		quit(1)
		return
	var root := packed.instantiate() as Node3D
	if root == null:
		push_error("City GLB root is not Node3D.")
		quit(1)
		return
	get_root().add_child(root)
	await process_frame
	var mesh_nodes := root.find_children("*", "MeshInstance3D", true, false)
	if mesh_nodes.size() < 40:
		push_error("Cyberpunk city imported fewer than 40 mesh instances: %d" % mesh_nodes.size())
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
		push_error("Cyberpunk city has no usable 3D mesh bounds.")
		root.free()
		quit(1)
		return
	print("CYBERPUNK CITY VERIFIED: mesh_instances=", mesh_nodes.size(), " bounds=", combined, " materials=", root.find_children("*", "MeshInstance3D", true, false).size())
	root.free()
	quit(0)
