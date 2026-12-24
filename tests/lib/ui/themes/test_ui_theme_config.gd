extends GdUnitTestSuite
## UiThemeConfig: it picks the colours for a background, and builds each text role its size
## and font, and each time, with the player's settings applied. A role it does not have is an error.
## ARC-20, ART-01, PLAT-11.

const JOST: Font = preload("res://assets/fonts/jost/jost.ttf")
const DARK_SKY: Color = Color("#2C293C")
const LIGHT_SKY: Color = Color("#BFE3DC")
const DIGITS: String = "0123456789"
const ONES: String = "1111111111"
const SIZE: int = 20

var _theme: UiThemeConfig
var _settings: UiSettings


func before_test() -> void:
	_settings = UiSettings.new()
	_theme = UiThemeConfig.new()
	_theme.scales = UiScalesConfig.new()
	_theme.scales.font = JOST
	_theme.title = _role(UiScalesConfig.TextSize.LG, UiColourSchemeConfig.Ink.MAIN)
	_theme.body = _role(UiScalesConfig.TextSize.SM, UiColourSchemeConfig.Ink.MAIN)
	_theme.numeric = _role(UiScalesConfig.TextSize.MD, UiColourSchemeConfig.Ink.MAIN)
	_theme.caption = _role(UiScalesConfig.TextSize.XS, UiColourSchemeConfig.Ink.QUIET)
	_theme.on_dark = UiColourSchemeConfig.new()
	_theme.on_light = UiColourSchemeConfig.new()
	_theme.on_light.ink = Color.BLACK
	_theme.panel = UiSurfaceConfig.new()
	_theme.card = UiSurfaceConfig.new()
	_theme.control = UiSurfaceConfig.new()
	_theme.popup = UiSurfaceConfig.new()
	_theme.popup.radius = UiScalesConfig.Radius.SM


func test_a_dark_background_gets_the_colours_for_dark() -> void:
	assert_object(_theme.scheme_for(DARK_SKY)).is_same(_theme.on_dark)


func test_a_light_background_gets_the_colours_for_light() -> void:
	assert_object(_theme.scheme_for(LIGHT_SKY)).is_same(_theme.on_light)


func test_a_text_role_has_the_size_of_its_step() -> void:
	assert_int(_size(UiThemeConfig.TITLE)).is_equal(_theme.scales.text_lg)
	assert_int(_size(UiThemeConfig.CAPTION)).is_equal(_theme.scales.text_xs)


func test_the_players_text_scale_makes_every_role_larger() -> void:
	_theme.scales.text_sm = 10
	_settings.text_scale = 1.5

	assert_int(_size(UiThemeConfig.BODY)).is_equal(15)


func test_a_theme_without_colours_for_a_background_is_an_error() -> void:
	_theme.on_light = null

	await (
		assert_error(func() -> void: _theme.build_theme(_settings, _theme.scheme_for(LIGHT_SKY)))
		. is_push_error("Ui Theme has no colours for this background.")
	)


func test_a_role_the_theme_was_left_without_is_an_error() -> void:
	_theme.title = null

	await (
		assert_error(func() -> void: _theme.build_theme(_settings, _theme.on_dark))
		. is_push_error("Ui Theme has no text role 'Title'.")
	)


func test_a_role_is_written_at_its_weight() -> void:
	_theme.title.weight = 700

	var font: FontVariation = _font(UiThemeConfig.TITLE)

	assert_object(font.base_font).is_same(JOST)
	assert_array(font.variation_opentype.values()).is_equal([700])


func test_a_role_with_even_digits_writes_every_digit_as_wide() -> void:
	_theme.numeric.has_even_digits = true

	var font: Font = _font(UiThemeConfig.NUMERIC)

	assert_float(_width(font, ONES)).is_equal(_width(font, DIGITS))


func test_a_role_without_them_writes_a_one_narrower() -> void:
	var font: Font = _font(UiThemeConfig.BODY)

	assert_float(_width(font, ONES)).is_less(_width(font, DIGITS))


func test_a_role_with_tracking_takes_more_room() -> void:
	var plain: float = _width(_font(UiThemeConfig.BODY), DIGITS)
	_theme.body.tracking = 2

	assert_float(_width(_font(UiThemeConfig.BODY), DIGITS)).is_greater(plain)


func test_a_time_is_the_one_of_its_step() -> void:
	var built: Theme = _theme.build_theme(_settings, _theme.on_dark)

	assert_int(built.get_constant(UiThemeConfig.MOTION_NORMAL, UiThemeConfig.MOTION)).is_equal(
		roundi(_theme.scales.duration_normal * 1000.0)
	)


func test_with_less_motion_nothing_takes_time() -> void:
	_settings.reduces_motion = true

	var built: Theme = _theme.build_theme(_settings, _theme.on_dark)

	assert_int(built.get_constant(UiThemeConfig.MOTION_SLOW, UiThemeConfig.MOTION)).is_equal(0)


func _size(role: StringName) -> int:
	return _theme.build_theme(_settings, _theme.on_dark).get_font_size(
		UiThemeConfig.FONT_SIZE, role
	)


func _font(role: StringName) -> FontVariation:
	return _theme.build_theme(_settings, _theme.on_dark).get_font(UiThemeConfig.FONT, role)


func _role(size: UiScalesConfig.TextSize, ink: UiColourSchemeConfig.Ink) -> UiTextRoleConfig:
	var role := UiTextRoleConfig.new()
	role.size = size
	role.ink = ink
	return role


func _width(font: Font, text: String) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, SIZE).x
