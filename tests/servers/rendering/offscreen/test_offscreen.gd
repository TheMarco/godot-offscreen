# Run with a macOS editor build from the repository root:
# bin/godot.macos.editor.arm64 --offscreen --path tests/servers/rendering/offscreen --resolution 320x180 --script res://test_offscreen.gd
extends SceneTree


func _initialize() -> void:
	_check_frames.call_deferred()


func _check_frames() -> void:
	if DisplayServer.get_name() != "offscreen" or AudioServer.get_driver_name() != "Dummy":
		push_error("Expected the offscreen display and dummy audio drivers.")
		quit(1)
		return
	if DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE) != 0:
		push_error("Offscreen rendering created a native window.")
		quit(1)
		return

	var rect := ColorRect.new()
	root.add_child(rect)
	root.grab_focus()
	DisplayServer.window_move_to_foreground()

	var expected_size := Vector2i(320, 180)
	for color in [Color.RED, Color.GREEN]:
		if color == Color.GREEN:
			expected_size = Vector2i(256, 144)
			DisplayServer.window_set_size(expected_size)
		rect.size = expected_size
		rect.color = color
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		if image == null or image.get_size() != expected_size or not image.get_pixelv(expected_size / 2).is_equal_approx(color):
			push_error("Expected a fresh %s viewport texture filled with %s." % [expected_size, color])
			quit(1)
			return
	print("Offscreen rendering passed.")
	quit()


func _process(_delta: float) -> bool:
	if Engine.get_process_frames() > 10:
		push_error("Offscreen rendering did not produce two frames.")
		quit(1)
	return false
