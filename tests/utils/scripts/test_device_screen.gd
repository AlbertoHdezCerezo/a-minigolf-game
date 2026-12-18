extends GdUnitTestSuite
## DeviceScreen: a screen's size and safe area, read from a viewport, and the display's safe
## area brought from window pixels to viewport pixels. PLAT-07.

## The iPhone Pro: 1206 x 2622 pixels shown as 402 x 874 points, and what its Dynamic Island
## and home indicator leave.
const WINDOW: Vector2 = Vector2(1206.0, 2622.0)
const VIEWPORT: Vector2 = Vector2(402.0, 874.0)
const WHOLE: Rect2 = Rect2(0.0, 0.0, 402.0, 874.0)
const SAFE: Rect2 = Rect2(0.0, 62.0, 402.0, 778.0)


func test_a_screen_holds_the_size_and_safe_area_it_is_made_with() -> void:
	var screen := DeviceScreen.new(VIEWPORT, SAFE)

	assert_that(screen.size).is_equal(VIEWPORT)
	assert_that(screen.safe_area).is_equal(SAFE)


func test_of_gives_the_viewports_size_and_all_of_it_as_safe_off_a_phone() -> void:
	var viewport: SubViewport = auto_free(SubViewport.new())
	viewport.size = Vector2i(VIEWPORT)
	add_child(viewport)

	var screen: DeviceScreen = DeviceScreen.of(viewport)

	assert_that(screen.size).is_equal(VIEWPORT)
	assert_that(screen.safe_area).is_equal(WHOLE)


func test_window_to_viewport_scales_the_safe_area_from_window_pixels_to_viewport_pixels() -> void:
	var safe: Rect2 = DeviceScreen.window_to_viewport(
		Rect2(0.0, 186.0, 1206.0, 2334.0), WINDOW, VIEWPORT
	)

	assert_that(safe).is_equal(SAFE)


func test_window_to_viewport_cuts_a_safe_area_larger_than_the_window_to_the_viewport() -> void:
	var safe: Rect2 = DeviceScreen.window_to_viewport(
		Rect2(-100.0, -100.0, 3000.0, 3000.0), WINDOW, VIEWPORT
	)

	assert_that(safe).is_equal(WHOLE)


func test_window_to_viewport_gives_the_whole_viewport_when_no_safe_area_is_reported() -> void:
	assert_that(DeviceScreen.window_to_viewport(Rect2(), WINDOW, VIEWPORT)).is_equal(WHOLE)


func test_window_to_viewport_gives_the_whole_viewport_when_the_window_has_no_size() -> void:
	assert_that(DeviceScreen.window_to_viewport(SAFE, Vector2.ZERO, VIEWPORT)).is_equal(WHOLE)
