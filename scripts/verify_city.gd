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
	var mesh_count := root.find_children("*", "MeshInstance3D", true, false).size()
	if mesh_count < 100:
		push_error("City GLB imported fewer than 100 mesh instances: %d" % mesh_count)
		root.free()
		quit(1)
		return
	print("CITY ASSET VERIFIED: %d mesh instances; four copies will be placed by DriveMaster." % mesh_count)
	root.free()
	quit(0)
