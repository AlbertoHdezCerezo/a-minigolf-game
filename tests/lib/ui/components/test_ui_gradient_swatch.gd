extends GdUnitTestSuite
## UiGradientSwatch: a round sample of a gradient, that takes no press. ARC-21.

const UiRootFixture := preload("res://tests/lib/ui/components/ui_root_fixture.gd")

var _swatch: UiGradientSwatch


func before_test() -> void:
	var root: UiRoot = auto_free(UiRootFixture.make())
	add_child(root)
	_swatch = UiGradientSwatch.new()
	_swatch.custom_minimum_size = Vector2(16.0, 16.0)
	root.add_child(_swatch)


func test_it_takes_no_press() -> void:
	assert_int(_swatch.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)


func test_it_draws_with_and_without_a_gradient() -> void:
	await get_tree().process_frame
	_swatch.gradient = Gradient.new()
	await get_tree().process_frame

	assert_object(_swatch.gradient).is_not_null()
