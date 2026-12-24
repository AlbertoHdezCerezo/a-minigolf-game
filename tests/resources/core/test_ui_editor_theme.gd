extends GdUnitTestSuite
## The dense UI theme of the tools, as saved in resources/core/ui/editor/: every part of
## it is there, it builds without an error, its controls are smaller than the game's, and
## a control under the pointer is filled. ARC-20, ARC-21.

const EDITOR_THEME: UiThemeConfig = preload("res://resources/core/ui/editor/ui_editor_theme.tres")
const GAME_THEME: UiThemeConfig = preload("res://resources/core/ui/ui_theme.tres")


func test_every_part_of_the_theme_is_there() -> void:
	var parts: Array[Resource] = [
		EDITOR_THEME.scales,
		EDITOR_THEME.scales.font,
		EDITOR_THEME.title,
		EDITOR_THEME.body,
		EDITOR_THEME.numeric,
		EDITOR_THEME.caption,
		EDITOR_THEME.on_dark,
		EDITOR_THEME.on_light,
		EDITOR_THEME.panel,
		EDITOR_THEME.card,
		EDITOR_THEME.control,
		EDITOR_THEME.popup,
	]

	for part: Resource in parts:
		assert_object(part).is_not_null()


func test_it_builds_a_theme_for_both_backgrounds() -> void:
	var settings := UiSettings.new()

	for scheme: UiColourSchemeConfig in [EDITOR_THEME.on_dark, EDITOR_THEME.on_light]:
		var built: Theme = EDITOR_THEME.build_theme(settings, scheme)

		assert_object(built.get_color(UiThemeConfig.INK_MAIN, UiThemeConfig.INK)).is_equal(
			scheme.ink
		)


func test_its_controls_are_smaller_than_the_games() -> void:
	for step: UiScalesConfig.ControlSize in UiScalesConfig.ControlSize.values():
		assert_int(EDITOR_THEME.scales.control_size(step)).is_less(
			GAME_THEME.scales.control_size(step)
		)


func test_a_control_under_the_pointer_is_filled() -> void:
	assert_float(EDITOR_THEME.on_dark.hover.a).is_greater(0.0)
	assert_float(EDITOR_THEME.on_light.hover.a).is_greater(0.0)


func test_what_is_written_on_a_fill_of_the_ink_can_be_read() -> void:
	for scheme: UiColourSchemeConfig in [EDITOR_THEME.on_dark, EDITOR_THEME.on_light]:
		var difference: float = absf(
			scheme.ink.get_luminance() - scheme.ink_inverse.get_luminance()
		)

		assert_float(difference).is_greater(0.5)


func test_its_outlines_are_a_pixel_and_a_half_wide() -> void:
	for surface: UiSurfaceConfig in [EDITOR_THEME.control, EDITOR_THEME.card, EDITOR_THEME.popup]:
		assert_float(surface.border_width).is_equal(1.5)
