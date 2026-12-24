extends GdUnitTestSuite
## The game's UI theme, as saved in resources/core/ui/: every part of it is there, numbers
## keep their digits as wide, and the card looks the same over every background. ARC-20,
## ART-01.

const UI_THEME: UiThemeConfig = preload("res://resources/core/ui/ui_theme.tres")


func test_every_part_of_the_theme_is_there() -> void:
	assert_object(UI_THEME.scales).is_not_null()
	assert_object(UI_THEME.scales.font).is_not_null()
	assert_object(UI_THEME.title).is_not_null()
	assert_object(UI_THEME.body).is_not_null()
	assert_object(UI_THEME.numeric).is_not_null()
	assert_object(UI_THEME.caption).is_not_null()
	assert_object(UI_THEME.on_dark).is_not_null()
	assert_object(UI_THEME.on_light).is_not_null()
	assert_object(UI_THEME.panel).is_not_null()
	assert_object(UI_THEME.card).is_not_null()
	assert_object(UI_THEME.control).is_not_null()
	assert_object(UI_THEME.popup).is_not_null()


func test_numbers_keep_their_digits_as_wide() -> void:
	assert_bool(UI_THEME.numeric.has_even_digits).is_true()


func test_the_card_looks_the_same_over_every_background() -> void:
	assert_object(UI_THEME.card.background_in(UI_THEME.on_light)).is_equal(
		UI_THEME.card.background_in(UI_THEME.on_dark)
	)


func test_the_panel_takes_the_colours_of_its_background() -> void:
	assert_object(UI_THEME.panel.border_in(UI_THEME.on_light)).is_equal(UI_THEME.on_light.border)
