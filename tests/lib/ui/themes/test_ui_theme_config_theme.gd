extends GdUnitTestSuite
## UiThemeConfig's built theme: a Godot theme with one Label variation for each text role,
## in the size the player's settings ask for and the colours of the scheme it is given. A
## label that names no role is written as the body. ARC-20, PLAT-11.

const JOST: Font = preload("res://assets/fonts/jost/jost.ttf")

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


func test_a_theme_without_scales_is_an_error() -> void:
	_theme.scales = null

	await (
		assert_error(func() -> void: _theme.build_theme(_settings, _theme.on_dark))
		. is_push_error("Ui Theme has no scales.")
	)


func test_the_built_theme_has_a_label_variation_for_each_text_role() -> void:
	var built: Theme = _theme.build_theme(_settings, _theme.on_dark)

	for role: StringName in UiThemeConfig.TEXT_ROLES:
		assert_str(built.get_type_variation_base(role)).is_equal("Label")


func test_the_built_theme_gives_a_role_its_size_and_ink() -> void:
	_settings.text_scale = 1.5
	_theme.on_dark.ink_quiet = Color.RED

	var built: Theme = _theme.build_theme(_settings, _theme.on_dark)

	assert_int(built.get_font_size(&"font_size", UiThemeConfig.CAPTION)).is_equal(
		roundi(_theme.scales.text_xs * 1.5)
	)
	assert_object(built.get_color(&"font_color", UiThemeConfig.CAPTION)).is_equal(Color.RED)


func test_the_built_theme_writes_in_the_colours_of_the_scheme_it_is_given() -> void:
	var built: Theme = _theme.build_theme(_settings, _theme.on_light)

	assert_object(built.get_color(&"font_color", UiThemeConfig.BODY)).is_equal(Color.BLACK)


func test_a_label_that_names_no_role_is_written_as_the_body() -> void:
	var built: Theme = _theme.build_theme(_settings, _theme.on_light)

	assert_int(built.default_font_size).is_equal(_theme.scales.text_sm)
	assert_int(built.get_font_size(&"font_size", &"Label")).is_equal(_theme.scales.text_sm)
	assert_object(built.get_color(&"font_color", &"Label")).is_equal(Color.BLACK)


func test_a_label_that_names_its_role_is_written_in_it() -> void:
	var root: Control = auto_free(Control.new())
	var label := Label.new()
	label.theme_type_variation = UiThemeConfig.TITLE
	root.add_child(label)
	add_child(root)

	root.theme = _theme.build_theme(_settings, _theme.on_dark)

	assert_int(label.get_theme_font_size(&"font_size")).is_equal(_theme.scales.text_lg)


func test_the_built_theme_gives_a_panel_its_surface() -> void:
	_theme.panel.padding_x = UiScalesConfig.Space.LG

	var built: Theme = _theme.build_theme(_settings, _theme.on_dark)

	assert_object(built.get_color(UiThemeConfig.BORDER, UiThemeConfig.PANEL)).is_equal(
		_theme.on_dark.border
	)
	assert_int(built.get_constant(UiThemeConfig.PADDING_X, UiThemeConfig.PANEL)).is_equal(
		_theme.scales.space_lg
	)
	assert_int(built.get_constant(UiThemeConfig.CORNER_RADIUS, UiThemeConfig.PANEL)).is_equal(
		roundi(UiScalesConfig.FULL_RADIUS)
	)


func test_a_card_is_a_panel_with_its_own_surface() -> void:
	_theme.card.radius = UiScalesConfig.Radius.MD

	var built: Theme = _theme.build_theme(_settings, _theme.on_dark)

	assert_str(built.get_type_variation_base(UiThemeConfig.CARD)).is_equal("UiPanel")
	assert_int(built.get_constant(UiThemeConfig.CORNER_RADIUS, UiThemeConfig.CARD)).is_equal(
		roundi(_theme.scales.radius_md)
	)


func test_the_built_theme_holds_the_inks_of_the_scheme() -> void:
	var built: Theme = _theme.build_theme(_settings, _theme.on_light)

	assert_object(built.get_color(UiThemeConfig.INK_MAIN, UiThemeConfig.INK)).is_equal(
		_theme.on_light.ink
	)
	assert_object(built.get_color(UiThemeConfig.INK_FAINT, UiThemeConfig.INK)).is_equal(
		_theme.on_light.ink_faint
	)


func test_a_theme_without_a_surface_is_an_error() -> void:
	_theme.card = null

	await (
		assert_error(func() -> void: _theme.build_theme(_settings, _theme.on_dark))
		. is_push_error("Ui Theme has no surface 'UiCard'.")
	)


func _role(size: UiScalesConfig.TextSize, ink: UiColourSchemeConfig.Ink) -> UiTextRoleConfig:
	var role := UiTextRoleConfig.new()
	role.size = size
	role.ink = ink
	return role
