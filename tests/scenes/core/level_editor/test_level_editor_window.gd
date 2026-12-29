extends GdUnitTestSuite
## LevelEditorWindow: while it is in the tree the window is drawn at a whole scale, not
## stretched, and has the size asked for, if any; after it the window is as it was. ARC-24.

const WIDE: Vector2i = Vector2i(1000, 600)

var _window: Window
var _size: Vector2i
var _position: Vector2i
var _mode: Window.ContentScaleMode
var _factor: float


func before_test() -> void:
	_window = get_window()
	_size = _window.size
	_position = _window.position
	_mode = _window.content_scale_mode
	_factor = _window.content_scale_factor


func test_the_picture_is_not_stretched_and_its_scale_is_whole() -> void:
	_open(Vector2i.ZERO)

	assert_int(_window.content_scale_mode).is_equal(Window.CONTENT_SCALE_MODE_DISABLED)
	assert_float(fmod(_window.content_scale_factor, 1.0)).is_equal(0.0)


func test_the_window_takes_the_size_at_its_scale() -> void:
	_open(WIDE)

	assert_vector(_window.size).is_equal(Vector2i(Vector2(WIDE) * _window.content_scale_factor))


func test_without_a_size_the_window_keeps_its_own() -> void:
	_open(Vector2i.ZERO)

	assert_vector(_window.size).is_equal(_size)


func test_after_it_the_window_is_as_it_was() -> void:
	var opened: LevelEditorWindow = _open(WIDE)

	remove_child(opened)

	assert_vector(_window.size).is_equal(_size)
	assert_vector(_window.position).is_equal(_position)
	assert_int(_window.content_scale_mode).is_equal(_mode)
	assert_float(_window.content_scale_factor).is_equal(_factor)


func _open(wanted: Vector2i) -> LevelEditorWindow:
	var opened: LevelEditorWindow = auto_free(LevelEditorWindow.new())
	opened.size = wanted
	add_child(opened)
	return opened
