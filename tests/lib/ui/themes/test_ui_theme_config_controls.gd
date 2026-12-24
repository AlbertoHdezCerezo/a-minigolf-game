extends GdUnitTestSuite
## UiThemeConfig's built theme, for controls: the surfaces of a control and of a popup,
## the heights of a control, the inks for a fill, a hover, a danger and a success, and
## whether the device has a keyboard. A node under the theme reads them. ARC-20, ARC-21,
## PLAT-11.

const UiRootFixture := preload("res://tests/lib/ui/components/ui_root_fixture.gd")

var _root: UiRoot
var _theme: UiThemeConfig
var _node: Control


func before_test() -> void:
	_root = auto_free(UiRootFixture.make())
	_theme = _root.ui_theme
	_theme.scales.control_sm = 21
	_theme.scales.control_md = 22
	_theme.scales.control_lg = 23
	_theme.on_dark.ink_inverse = Color.DARK_BLUE
	_theme.on_dark.hover = Color(1.0, 1.0, 1.0, 0.3)
	_theme.on_dark.danger = Color.RED
	_theme.on_dark.positive = Color.GREEN
	_node = Control.new()
	_root.add_child(_node)
	add_child(_root)


func test_a_control_and_a_popup_are_panels_with_their_own_surface() -> void:
	_theme.popup.radius = UiScalesConfig.Radius.SM
	_theme.control.radius = UiScalesConfig.Radius.MD
	var built: Theme = _theme.build_theme(_root.settings, _theme.on_dark)

	assert_str(built.get_type_variation_base(UiThemeConfig.CONTROL)).is_equal(UiThemeConfig.PANEL)
	assert_str(built.get_type_variation_base(UiThemeConfig.POPUP)).is_equal(UiThemeConfig.PANEL)
	assert_int(built.get_constant(UiThemeConfig.CORNER_RADIUS, UiThemeConfig.POPUP)).is_equal(
		roundi(_theme.scales.radius_sm)
	)
	assert_int(built.get_constant(UiThemeConfig.CORNER_RADIUS, UiThemeConfig.CONTROL)).is_equal(
		roundi(_theme.scales.radius_md)
	)


func test_a_theme_without_a_control_surface_is_an_error() -> void:
	_theme.control = null

	await (
		assert_error(func() -> void: _theme.build_theme(_root.settings, _theme.on_dark))
		. is_push_error("Ui Theme has no surface 'UiControl'.")
	)


func test_a_node_reads_the_height_of_each_control_size() -> void:
	var heights: Array[float] = []
	for step: UiScalesConfig.ControlSize in UiScalesConfig.ControlSize.values():
		heights.append(UiThemeConfig.control_height_in(_node, step))

	assert_array(heights).is_equal([21.0, 22.0, 23.0])


func test_a_node_reads_the_inks_of_the_scheme() -> void:
	var inks: Dictionary[StringName, Color] = {
		UiThemeConfig.INK_INVERSE: Color.DARK_BLUE,
		UiThemeConfig.INK_HOVER: Color(1.0, 1.0, 1.0, 0.3),
		UiThemeConfig.INK_DANGER: Color.RED,
		UiThemeConfig.INK_POSITIVE: Color.GREEN,
		UiThemeConfig.INK_MAIN: _theme.on_dark.ink,
	}

	for role: StringName in inks:
		assert_object(UiThemeConfig.ink_in(_node, role)).is_equal(inks[role])


func test_a_node_reads_a_border_of_a_pixel_and_a_half() -> void:
	_theme.control.border_width = 1.5
	_theme.control.emit_changed()

	assert_float(UiThemeConfig.border_width_in(_node)).is_equal(1.5)
	assert_float(UiThemeConfig.border_width_in(_node, UiThemeConfig.POPUP)).is_equal(
		_theme.popup.border_width
	)


func test_a_node_reads_whether_there_is_a_keyboard() -> void:
	assert_bool(UiThemeConfig.has_keyboard_in(_node)).is_true()

	_root.settings.has_keyboard = false

	assert_bool(UiThemeConfig.has_keyboard_in(_node)).is_false()


func test_a_node_reads_how_long_a_motion_takes() -> void:
	_root.settings.reduces_motion = false
	_theme.scales.duration_fast = 0.25
	_theme.scales.emit_changed()

	assert_float(UiThemeConfig.duration_in(_node, UiThemeConfig.MOTION_FAST)).is_equal(0.25)


func test_with_less_motion_a_motion_takes_no_time() -> void:
	_root.settings.reduces_motion = true

	assert_float(UiThemeConfig.duration_in(_node, UiThemeConfig.MOTION_FAST)).is_equal(0.0)
