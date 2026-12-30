extends GdUnitTestSuite
## LevelGameHudConfig: it picks the inks that read over a background, light ones over a dark
## background and dark ones over a light one, tints the glass with the other ink, and writes
## the zoom as a percentage in steps, and says how far around a glass the screen is copied.
## HUD-01, HUD-02, HUD-03, ART-01.

const TOLERANCE: float = 0.0001
const DARK_SKY: Color = Color("#3A3647")
const LIGHT_SKY: Color = Color("#BFE3DC")

var _config: LevelGameHudConfig


func before_test() -> void:
	_config = LevelGameHudConfig.new()


func test_a_dark_background_gets_the_light_ink() -> void:
	assert_object(_config.ink_on(DARK_SKY)).is_equal(_config.light_ink)
	assert_object(_config.accent_on(DARK_SKY)).is_equal(_config.light_accent)


func test_a_light_background_gets_the_dark_ink() -> void:
	assert_object(_config.ink_on(LIGHT_SKY)).is_equal(_config.dark_ink)
	assert_object(_config.accent_on(LIGHT_SKY)).is_equal(_config.dark_accent)


func test_the_glass_is_tinted_faintly_with_the_ink_not_written_in() -> void:
	var tint: Color = _config.tint_on(DARK_SKY)

	assert_object(Color(tint, 1.0)).is_equal(Color(_config.dark_ink, 1.0))
	assert_float(tint.a).is_equal_approx(_config.tint_opacity, TOLERANCE)


func test_the_luminance_that_counts_as_light_is_tuned() -> void:
	_config.light_background_luminance = 0.1

	assert_object(_config.ink_on(DARK_SKY)).is_equal(_config.dark_ink)


func test_the_zoom_is_a_percentage_to_the_nearest_step() -> void:
	_config.zoom_step = 5

	assert_int(_config.zoom_percent(1.0)).is_equal(100)
	assert_int(_config.zoom_percent(1.52)).is_equal(150)
	assert_int(_config.zoom_percent(1.53)).is_equal(155)
	assert_int(_config.zoom_percent(3.0)).is_equal(300)


func test_the_screen_is_copied_further_around_a_glass_that_blurs_more() -> void:
	_config.blur = 3.0
	var reach: float = _config.get_blur_reach()

	_config.blur = 4.0

	assert_float(_config.get_blur_reach()).is_equal_approx(reach * 2.0, TOLERANCE)
