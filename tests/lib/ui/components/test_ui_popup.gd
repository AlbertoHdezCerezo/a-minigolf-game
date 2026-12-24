extends GdUnitTestSuite
## UiPopup: what opens over the rest. It is filled with the ink, whatever is behind it.
## ARC-21.

const UiStage := preload("res://tests/lib/ui/components/ui_stage.gd")

var _stage: UiStage
var _popup: UiPopup


func before_test() -> void:
	_stage = UiStage.new(self)
	_popup = UiPopup.new()
	_stage.add(_popup, Vector2.ZERO, true)


func test_it_is_filled_with_the_ink() -> void:
	assert_object(_stage.background_of(_popup)).is_equal(_stage.scheme.ink)
	assert_object(_stage.border_of(_popup)).is_equal(_stage.scheme.ink)


func test_over_a_light_background_it_takes_the_dark_ink() -> void:
	_stage.root.background = Color.WHITE

	assert_object(_stage.background_of(_popup)).is_equal(_stage.root.ui_theme.on_light.ink)


func test_it_is_a_popup_surface() -> void:
	assert_str(_popup.theme_type_variation).is_equal(UiThemeConfig.POPUP)
