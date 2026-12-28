extends GdUnitTestSuite
## UiButton: a button with words, and an icon or a key cap beside them when it is given
## one. It is as tall as the theme's control size it is asked for, and its words follow
## its fill. ARC-21, ARC-11.

const UiStage := preload("res://tests/lib/ui/components/ui_stage.gd")

const BUTTON: PackedScene = preload("res://lib/ui/components/ui_button.tscn")
const AT: Vector2 = Vector2(100.0, 100.0)

var _stage: UiStage
var _button: UiButton


func before_test() -> void:
	_stage = UiStage.new(self)
	_button = BUTTON.instantiate()
	_button.text = "Save"
	_stage.add(_button, AT)
	await get_tree().process_frame


func test_it_shows_its_words() -> void:
	assert_str(_label().text).is_equal("Save")


func test_a_tap_on_it_says_pressed() -> void:
	var presses: Array[bool] = []
	_button.pressed.connect(func() -> void: presses.append(true))

	_stage.tap(_button)

	assert_int(presses.size()).is_equal(1)


func test_without_an_icon_it_shows_none() -> void:
	assert_bool(_icon().visible).is_false()


func test_it_shows_the_icon_it_is_given() -> void:
	var icon := PlaceholderTexture2D.new()

	_button.icon = icon

	assert_bool(_icon().visible).is_true()
	assert_object(_icon().texture).is_same(icon)


func test_without_a_gradient_it_shows_no_sample() -> void:
	assert_array(_samples()).is_empty()


func test_it_shows_a_sample_of_the_gradient_it_is_given_before_its_words() -> void:
	var gradient := Gradient.new()

	_button.gradient = gradient

	assert_int(_samples().size()).is_equal(1)
	assert_object(_samples()[0].gradient).is_same(gradient)
	assert_bool(_samples()[0].visible).is_true()
	assert_int(_samples()[0].get_index()).is_less(_label().get_index())


func test_its_sample_goes_when_its_gradient_is_taken_away() -> void:
	_button.gradient = Gradient.new()

	_button.gradient = null

	assert_bool(_samples()[0].visible).is_false()


func test_its_icon_sits_nearer_the_edge_than_its_words() -> void:
	var without: int = _button.get_theme_constant(UiPanel.MARGIN_LEFT)

	_button.icon = PlaceholderTexture2D.new()

	assert_int(_button.get_theme_constant(UiPanel.MARGIN_LEFT)).is_equal(
		without - _button.icon_pull
	)
	assert_int(_button.get_theme_constant(UiPanel.MARGIN_RIGHT)).is_equal(without)


func test_it_shows_the_key_it_is_given() -> void:
	_button.key_hint = "D"

	assert_bool(_key().visible).is_true()
	assert_str(_key().key).is_equal("D")


func test_it_is_as_tall_as_the_step_it_is_asked_for() -> void:
	var scales: UiScalesConfig = _stage.root.ui_theme.scales

	_button.size_step = UiScalesConfig.ControlSize.LG
	await get_tree().process_frame

	assert_float(_button.size.y).is_equal(float(scales.control_lg))


func test_its_words_are_in_the_ink() -> void:
	assert_object(_ink_of(_label())).is_equal(_stage.scheme.ink)


func test_on_its_words_and_key_are_in_the_inverse_ink() -> void:
	_button.key_hint = "D"

	_button.is_on = true

	assert_object(_ink_of(_label())).is_equal(_stage.scheme.ink_inverse)
	assert_bool(_key().is_inverse).is_true()


func _label() -> Label:
	return _button.get_node("%Text")


func _icon() -> TextureRect:
	return _button.get_node("%Icon")


func _key() -> UiKeyHint:
	return _button.get_node("%Key")


func _ink_of(label: Label) -> Color:
	return label.get_theme_color(UiThemeConfig.FONT_COLOR)


func _samples() -> Array[UiGradientSwatch]:
	var samples: Array[UiGradientSwatch] = []
	for node: Node in _button.find_children("*", "UiGradientSwatch", true, false):
		samples.append(node as UiGradientSwatch)
	return samples
