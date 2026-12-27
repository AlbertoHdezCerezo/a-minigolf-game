extends GdUnitTestSuite
## UiColourSwatch: a round sample of one colour, that can be pressed. ARC-21, ARC-11.

const UiStage := preload("res://tests/lib/ui/components/ui_stage.gd")

const SWATCH: PackedScene = preload("res://lib/ui/components/ui_colour_swatch.tscn")
const AT: Vector2 = Vector2(100.0, 100.0)

var _stage: UiStage
var _swatch: UiColourSwatch


func before_test() -> void:
	_stage = UiStage.new(self)
	_swatch = SWATCH.instantiate()
	_swatch.colour = Color.RED
	_stage.add(_swatch, AT)
	await get_tree().process_frame


func test_a_press_on_it_says_pressed() -> void:
	var presses: Array[bool] = []
	_swatch.pressed.connect(func() -> void: presses.append(true))

	_stage.tap(_swatch)

	assert_int(presses.size()).is_equal(1)


func test_it_keeps_the_colour_it_is_given() -> void:
	_swatch.colour = Color.BLUE

	assert_object(_swatch.colour).is_equal(Color.BLUE)


func test_it_has_a_size_of_its_own() -> void:
	assert_float(_swatch.size.x).is_greater(0.0)
	assert_float(_swatch.size.x).is_equal(_swatch.size.y)


func test_it_keeps_whether_its_colour_is_changed() -> void:
	assert_bool(_swatch.is_changed).is_false()

	_swatch.is_changed = true

	assert_bool(_swatch.is_changed).is_true()
