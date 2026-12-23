extends GdUnitTestSuite
## LevelEditorLook: the ink that reads on a sky, how much two colours stand apart, the
## typeface, and the theme the editor's controls read their colours from.


func test_the_ink_is_dark_over_a_light_sky_and_white_over_a_dark_one() -> void:
	(
		assert_bool(
			LevelEditorLook.ink_over(Color("#F6E7C8")).is_equal_approx(LevelEditorLook.DARK_INK)
		)
		. is_true()
	)
	(
		assert_bool(LevelEditorLook.ink_over(Color("#42405A")).is_equal_approx(LevelEditorLook.INK))
		. is_true()
	)


func test_contrast_is_one_for_the_same_colour_and_twenty_one_for_black_on_white() -> void:
	assert_float(LevelEditorLook.contrast(Color.RED, Color.RED)).is_equal_approx(1.0, 0.001)
	assert_float(LevelEditorLook.contrast(Color.BLACK, Color.WHITE)).is_equal_approx(21.0, 0.01)
	assert_float(LevelEditorLook.contrast(Color.WHITE, Color.BLACK)).is_equal_approx(21.0, 0.01)


func test_a_font_is_inter_at_its_weight_made_once_for_each_weight() -> void:
	var semibold: FontVariation = LevelEditorLook.font()

	assert_object(LevelEditorLook.font(LevelEditorLook.SEMIBOLD)).is_same(semibold)
	assert_object(LevelEditorLook.font(LevelEditorLook.MEDIUM)).is_not_same(semibold)
	assert_object(semibold.base_font).is_same(LevelEditorLook.INTER)
	var axis: int = TextServerManager.get_primary_interface().name_to_tag("wght")
	assert_int(semibold.variation_opentype[axis]).is_equal(600)
	assert_str(LevelEditorLook.INTER.get_font_name()).contains("Inter")


func test_the_theme_gives_controls_their_ink_and_surface() -> void:
	var holder: Control = auto_free(Control.new())
	var child := Control.new()
	holder.add_child(child)
	add_child(holder)

	holder.theme = LevelEditorLook.theme(Color.RED, Color.BLUE)

	assert_bool(LevelEditorLook.ink_of(child).is_equal_approx(Color.RED)).is_true()
	assert_bool(LevelEditorLook.surface_of(child).is_equal_approx(Color.BLUE)).is_true()
	assert_object(LevelEditorLook.medium_of(child)).is_same(
		LevelEditorLook.font(LevelEditorLook.MEDIUM)
	)


func test_a_control_outside_the_editor_is_white_on_the_glass_surface() -> void:
	var alone: Control = auto_free(Control.new())
	add_child(alone)

	assert_bool(LevelEditorLook.ink_of(alone).is_equal_approx(LevelEditorLook.INK)).is_true()
	(
		assert_bool(
			LevelEditorLook.surface_of(alone).is_equal_approx(LevelEditorLook.GLASS_SURFACE)
		)
		. is_true()
	)


func test_the_theme_sizes_each_kind_of_label_and_fades_a_note() -> void:
	var theme: Theme = LevelEditorLook.theme(Color.WHITE, Color.BLACK)

	assert_int(theme.get_font_size(&"font_size", LevelEditorLook.TITLE)).is_equal(15)
	assert_int(theme.get_font_size(&"font_size", LevelEditorLook.HEADING)).is_equal(13)
	assert_int(theme.get_font_size(&"font_size", &"Label")).is_equal(12)
	assert_int(theme.get_font_size(&"font_size", LevelEditorLook.WINDOW_TITLE)).is_equal(24)
	assert_float(theme.get_color(&"font_color", LevelEditorLook.NOTE_LABEL).a).is_equal_approx(
		LevelEditorLook.NOTE, 0.001
	)


func test_a_tooltip_is_the_ink_with_words_in_the_surface_colour() -> void:
	var theme: Theme = LevelEditorLook.theme(Color.WHITE, Color.NAVY_BLUE)

	var tag: StyleBoxFlat = theme.get_stylebox(&"panel", &"TooltipPanel")
	assert_bool(tag.bg_color.is_equal_approx(Color.WHITE)).is_true()
	(
		assert_bool(
			theme.get_color(&"font_color", &"TooltipLabel").is_equal_approx(Color.NAVY_BLUE)
		)
		. is_true()
	)
