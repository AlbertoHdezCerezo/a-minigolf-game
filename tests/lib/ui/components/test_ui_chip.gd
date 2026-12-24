extends GdUnitTestSuite
## UiChip: a small label that says a state and is never pressed, on a faint fill with no
## outline. A tone adds a dot; filled, its words are in the inverse ink. ARC-21.

const UiStage := preload("res://tests/lib/ui/components/ui_stage.gd")

const CHIP: PackedScene = preload("res://lib/ui/components/ui_chip.tscn")

var _stage: UiStage
var _chip: UiChip


func before_test() -> void:
	_stage = UiStage.new(self)
	_chip = CHIP.instantiate()
	_chip.text = "Saved"
	_stage.add(_chip, Vector2.ZERO, true)


func test_it_shows_its_words() -> void:
	assert_str(_label().text).is_equal("Saved")


func test_plain_it_has_no_dot() -> void:
	assert_bool(_dot().visible).is_false()


func test_a_tone_gives_it_a_dot() -> void:
	_chip.tone = UiChip.Tone.POSITIVE

	assert_bool(_dot().visible).is_true()


func test_its_words_are_in_the_ink() -> void:
	assert_object(_ink()).is_equal(_stage.scheme.ink)


func test_it_has_a_faint_fill_of_the_inverse_ink_and_no_outline() -> void:
	var fill := Color(_stage.scheme.ink_inverse, _chip.fill_strength)

	assert_object(_stage.background_of(_chip)).is_equal(fill)
	assert_float(_stage.border_of(_chip).a).is_equal(0.0)


func test_filled_it_is_in_the_ink_and_its_words_in_the_inverse() -> void:
	_chip.is_filled = true

	assert_object(_stage.background_of(_chip)).is_equal(_stage.scheme.ink)
	assert_object(_ink()).is_equal(_stage.scheme.ink_inverse)


func test_it_is_at_least_as_tall_as_the_small_control() -> void:
	var height: float = float(_stage.root.ui_theme.scales.control_sm)

	assert_float(_chip.custom_minimum_size.y).is_equal(height)


func _label() -> Label:
	return _chip.get_node("%Text")


func _dot() -> Control:
	return _chip.get_node("%Dot")


func _ink() -> Color:
	return _label().get_theme_color(UiThemeConfig.FONT_COLOR)
