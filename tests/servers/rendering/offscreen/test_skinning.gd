# Run from the repository root on macOS:
# bin/offscreen/godot --rendering-method gl_compatibility --path tests/servers/rendering/offscreen --quit-after 60 --script res://test_skinning.gd
extends SceneTree


func _initialize() -> void:
	_check_skinning.call_deferred()


func _check_skinning() -> void:
	if DisplayServer.get_name() != "offscreen" or RenderingServer.get_current_rendering_method() != "gl_compatibility":
		push_error("This test requires offscreen Compatibility rendering.")
		quit(1)
		return

	root.size = Vector2i(128, 128)
	RenderingServer.set_default_clear_color(Color.BLACK)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 4.0
	camera.position.z = 2.0
	root.add_child(camera)

	# Bind every vertex to a single bone. No imported assets or animation player.
	var skeleton := Skeleton3D.new()
	skeleton.add_bone("root")
	root.add_child(skeleton)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.5, -0.5, 0), Vector3(0, 0.5, 0), Vector3(0.5, -0.5, 0)])
	arrays[Mesh.ARRAY_BONES] = PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	arrays[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array([1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.skin = Skin.new()
	instance.skin.add_bind(0, Transform3D.IDENTITY)
	instance.skeleton = NodePath("..")
	skeleton.add_child(instance)

	# One world unit moves the triangle 32 pixels in this orthographic view.
	for offset in [0, 1]:
		skeleton.set_bone_pose_position(0, Vector3(offset, 0, 0))
		await process_frame
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		if frame == null or frame.get_pixel(64 + offset * 32, 64).v < 0.9 or frame.get_pixel(96 - offset * 32, 64).v > 0.1:
			push_error("Skinned triangle missing or in the wrong position at bone offset %d." % offset)
			quit(1)
			return
	print("Offscreen skinning passed.")
	quit()
