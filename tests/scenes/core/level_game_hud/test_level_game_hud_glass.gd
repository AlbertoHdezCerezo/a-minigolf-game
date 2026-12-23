extends GdUnitTestSuite
## LevelGameHud's glass: the part of the screen it copies to blur is the part around the
## pill, and around the zoom, given in the screen's own pixels, wherever the pill is placed
## and however the view is stretched. HUD-01, HUD-02, PLAT-06.

const LEVEL_GAME_HUD: PackedScene = preload("res://scenes/core/level_game_hud/level_game_hud.tscn")
const TOLERANCE: Vector2 = Vector2.ONE * 0.01
## A phone screen in portrait, with a Dynamic Island and a home indicator.
const WITH_INSETS: Rect2 = Rect2(0.0, 62.0, 402.0, 778.0)
## A phone's screen has three pixels for each pixel of the game's viewport.
const STRETCH: float = 3.0

var _hud: LevelGameHud
var _config: LevelGameHudConfig
var _glass: Control
var _behind: BackBufferCopy
## The view's own transform and the window's own scale, put back after each test.
var _canvas_transform: Transform2D
var _content_scale: float


func before_test() -> void:
	_canvas_transform = get_viewport().canvas_transform
	_content_scale = get_window().content_scale_factor
	_config = LevelGameHudConfig.new()
	_hud = auto_free(LEVEL_GAME_HUD.instantiate())
	_hud.config = _config
	add_child(_hud)
	_glass = _hud.get_node("%Glass")
	_behind = _hud.get_node("%Behind")
	# The pill's containers give the glass its size on the next frame.
	await get_tree().process_frame


func after_test() -> void:
	get_viewport().canvas_transform = _canvas_transform
	get_window().content_scale_factor = _content_scale


func test_the_screen_is_copied_around_the_pill_where_it_is_placed() -> void:
	_hud.place_in(WITH_INSETS)

	_assert_copies(get_viewport().get_final_transform() * _around_the_glass())


func test_the_copy_is_in_screen_pixels_when_the_view_is_stretched() -> void:
	var stretch: Transform2D = Transform2D().scaled(Vector2.ONE * STRETCH)
	get_viewport().canvas_transform = stretch

	_hud.place_in(WITH_INSETS)

	_assert_copies(get_viewport().get_final_transform() * stretch * _around_the_glass())


func test_the_copy_follows_the_window_when_its_stretch_changes() -> void:
	var before: Rect2 = _behind.rect

	get_window().content_scale_factor = STRETCH

	assert_vector(_behind.rect.size).is_not_equal(before.size)
	_assert_copies(get_viewport().get_final_transform() * _around_the_glass())


func test_the_copy_grows_with_the_blur() -> void:
	_config.set_value(&"blur", 4.0)

	_assert_copies(get_viewport().get_final_transform() * _around_the_glass())


func test_the_screen_is_copied_around_the_zoom_once_it_shows() -> void:
	var zoom_glass: Control = _hud.get_node("%ZoomGlass")
	var zoom_behind: BackBufferCopy = _hud.get_node("%ZoomBehind")
	var reach: float = pow(2.0, _config.blur) * LevelGameHud.BLUR_REACH
	_config.zoom_fade_time = 0.0
	_hud.place_in(WITH_INSETS)

	_hud.show_zoom(1.5)
	# The zoom's containers give its glass its size on the next frame.
	await get_tree().process_frame

	var expected: Rect2 = (
		get_viewport().get_final_transform() * zoom_glass.get_global_rect().grow(reach)
	)
	assert_bool(zoom_glass.size.x > 0.0).is_true()
	assert_vector(zoom_behind.rect.position).is_equal_approx(expected.position, TOLERANCE)
	assert_vector(zoom_behind.rect.size).is_equal_approx(expected.size, TOLERANCE)


## Returns the glass and what the blur reads around it, in the viewport's pixels.
func _around_the_glass() -> Rect2:
	var reach: float = pow(2.0, _config.blur) * LevelGameHud.BLUR_REACH
	return _glass.get_global_rect().grow(reach)


func _assert_copies(expected: Rect2) -> void:
	assert_bool(_glass.size.x > 0.0).is_true()
	assert_vector(_behind.rect.position).is_equal_approx(expected.position, TOLERANCE)
	assert_vector(_behind.rect.size).is_equal_approx(expected.size, TOLERANCE)
