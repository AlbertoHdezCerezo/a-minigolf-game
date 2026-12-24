extends GdUnitTestSuite
## UiThemeConfig's parts: the theme announces a change of any of them, and of a part put in
## place of another; a part it let go of is no longer listened to. ARC-20, ARC-03.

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


func test_a_change_of_a_scale_is_announced_by_the_theme() -> void:
	monitor_signals(_theme, false)

	_theme.scales.set_value(&"text_sm", 14)

	await assert_signal(_theme).is_emitted("changed")


func test_a_change_of_a_role_is_announced_by_the_theme() -> void:
	monitor_signals(_theme, false)

	_theme.body.set_value(&"weight", 400)

	await assert_signal(_theme).is_emitted("changed")


func test_a_part_put_in_place_of_another_is_announced() -> void:
	monitor_signals(_theme, false)

	_theme.scales = UiScalesConfig.new()

	await assert_signal(_theme).is_emitted("changed")


func test_a_change_of_the_part_put_in_place_is_announced() -> void:
	_theme.on_dark = UiColourSchemeConfig.new()
	monitor_signals(_theme, false)

	_theme.on_dark.set_value(&"ink", Color.RED)

	await assert_signal(_theme).is_emitted("changed")


func test_a_part_two_fields_share_is_listened_to_while_one_still_holds_it() -> void:
	_theme.caption = _theme.body
	_theme.caption = UiTextRoleConfig.new()
	monitor_signals(_theme, false)

	_theme.body.set_value(&"weight", 400)

	await assert_signal(_theme).is_emitted("changed")


func test_a_part_that_was_replaced_is_no_longer_listened_to() -> void:
	var old_scales: UiScalesConfig = _theme.scales
	_theme.scales = UiScalesConfig.new()
	monitor_signals(_theme, false)

	old_scales.set_value(&"text_sm", 14)

	await assert_signal(_theme).wait_until(50).is_not_emitted("changed")


func _role(size: UiScalesConfig.TextSize, ink: UiColourSchemeConfig.Ink) -> UiTextRoleConfig:
	var role := UiTextRoleConfig.new()
	role.size = size
	role.ink = ink
	return role
