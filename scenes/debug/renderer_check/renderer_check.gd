extends Node3D
## Debug scene for #15: shows the Compatibility renderer features ARC-16 relies on,
## side by side. Cycles the `debug_check_color` global shader parameter after the
## first cycle, so the cube shows the value declared in the project settings first,
## then the values written at runtime.
##
## Run with `-- --capture=<prefix>` to save two screenshots and quit:
## `<prefix>-declared.png` before the first cycle, `<prefix>-runtime.png` after it.
##
## Refs: #15, ARC-16, PLAT-06

const GLOBAL_PARAMETER := &"debug_check_color"
const RUNTIME_COLORS: Array[Color] = [Color.CYAN, Color.YELLOW, Color.ORANGE]
const CAPTURE_ARG := "--capture="

var _next_color_index := 0

@onready var _cycle_timer: Timer = $CycleTimer


func _ready() -> void:
	_cycle_timer.timeout.connect(_on_cycle_timer_timeout)
	var capture_prefix := _capture_prefix()
	if capture_prefix.is_empty():
		return
	if DisplayServer.get_name() == "headless":
		push_error("--capture needs a renderer: run without --headless")
		get_tree().quit(1)
		return
	_capture(capture_prefix)


func _on_cycle_timer_timeout() -> void:
	RenderingServer.global_shader_parameter_set(GLOBAL_PARAMETER, RUNTIME_COLORS[_next_color_index])
	_next_color_index = (_next_color_index + 1) % RUNTIME_COLORS.size()


func _capture_prefix() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(CAPTURE_ARG):
			return arg.trim_prefix(CAPTURE_ARG)
	return ""


func _capture(prefix: String) -> void:
	var half_cycle := _cycle_timer.wait_time / 2.0
	await get_tree().create_timer(half_cycle).timeout
	await _save_screenshot(prefix + "-declared.png")
	await _cycle_timer.timeout
	await get_tree().create_timer(half_cycle).timeout
	await _save_screenshot(prefix + "-runtime.png")
	get_tree().quit()


func _save_screenshot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image == null:
		push_error("Could not read the viewport for %s" % path)
		return
	var error := image.save_png(path)
	if error != OK:
		push_error("Could not save the screenshot to %s: %s" % [path, error_string(error)])
