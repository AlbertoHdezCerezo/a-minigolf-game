extends GdUnitTestSuite
## LevelEditorTools: a button for each tool, one of them picked, with the place of its
## options level with it. ARC-21.

const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const UiRootFixture := preload("res://tests/lib/ui/components/ui_root_fixture.gd")
const PLUS: Texture2D = preload("res://lib/ui/components/icons/plus.svg")
const SCENE: PackedScene = preload(
	"res://scenes/core/editor/level_editor_hud/tools/level_editor_tools.tscn"
)

var _root: UiRoot
var _screen: FakeTouchScreen
var _part: LevelEditorTools
var _picked: Array[int] = []


func before_test() -> void:
	_root = auto_free(UiRootFixture.make())
	add_child(_root)
	_part = SCENE.instantiate()
	_root.add_child(_part)
	_part.position = Vector2(40.0, 40.0)
	_screen = FakeTouchScreen.new(get_viewport())
	_picked = []
	_part.icons = [PLUS, PLUS, PLUS] as Array[Texture2D]
	_part.hints = PackedStringArray(["Tiles", "Areas", "Ramps"])
	_part.keys = PackedStringArray(["1", "2"])
	_part.picked.connect(func(index: int) -> void: _picked.append(index))
	# The containers give the controls their places on the next frame.
	await get_tree().process_frame
	await get_tree().process_frame


func _tap(node: Node) -> void:
	_screen.tap(0, (node as Control).get_global_rect().get_center())


func test_it_has_a_button_for_each_tool_with_its_name_and_key() -> void:
	assert_str(_button(1).hint).is_equal("Areas")
	assert_str(_button(1).hint_key).is_equal("2")
	assert_str(_button(2).hint_key).is_empty()
	assert_bool(_button(0).is_on).is_true()


func test_a_press_on_a_tool_picks_it_and_keeps_the_buttons() -> void:
	var button: UiPressable = _button(2)

	_tap(button)

	assert_object(_button(2)).is_same(button)

	assert_array(_picked).is_equal([2])
	assert_int(_part.picked_index).is_equal(2)
	assert_bool(_button(2).is_on).is_true()


func test_a_press_on_the_picked_tool_is_said_apart() -> void:
	var again: Array[int] = []
	_part.pressed_again.connect(func(index: int) -> void: again.append(index))

	_tap(_button(0))

	assert_array(again).is_equal([0])
	assert_array(_picked).is_empty()


func test_the_options_are_level_with_the_picked_tool() -> void:
	var option := Control.new()
	option.custom_minimum_size = Vector2(20.0, 20.0)
	_part.get_options().add_child(option)
	_part.picked_index = 2
	await get_tree().process_frame
	await get_tree().process_frame

	assert_float(option.global_position.y).is_equal_approx(_button(2).global_position.y, 1.0)


func _button(index: int) -> UiPressable:
	return (_part.get_node("%Choice") as UiChoice).get_button(index)


func test_the_tools_stay_where_they_are_whichever_is_picked() -> void:
	var option := Control.new()
	option.custom_minimum_size = Vector2(60.0, 300.0)
	_part.get_options().add_child(option)
	await get_tree().process_frame
	var choice: Control = _part.get_node("%Choice")
	var before: Vector2 = choice.global_position
	var height: float = _part.size.y

	_part.picked_index = _part.icons.size() - 1
	await get_tree().process_frame
	await get_tree().process_frame

	assert_vector(choice.global_position).is_equal(before)
	assert_float(_part.size.y).is_equal(height)


func test_its_heading_is_over_the_middle_of_the_tools() -> void:
	var heading: Control = _part.get_node("ToolColumn/Heading")
	var choice: Control = _part.get_node("%Choice")

	var off: float = (
		heading.get_global_rect().get_center().x - choice.get_global_rect().get_center().x
	)
	assert_float(absf(off)).is_less_equal(0.5)
	assert_float(choice.global_position.y - heading.get_global_rect().end.y).is_greater_equal(10.0)


func test_options_too_tall_for_a_low_tool_end_with_the_tools() -> void:
	var option := Control.new()
	option.custom_minimum_size = Vector2(60.0, 80.0)
	_part.get_options().add_child(option)
	var choice: Control = _part.get_node("%Choice")

	_part.picked_index = _part.icons.size() - 1
	await get_tree().process_frame
	await get_tree().process_frame

	assert_float(option.get_global_rect().end.y).is_equal_approx(
		choice.get_global_rect().end.y, 1.0
	)


func test_options_taller_than_the_tools_start_at_the_first_tool() -> void:
	var option := Control.new()
	option.custom_minimum_size = Vector2(60.0, 2000.0)
	_part.get_options().add_child(option)
	var choice: UiChoice = _part.get_node("%Choice")

	_part.picked_index = _part.icons.size() - 1
	await get_tree().process_frame
	await get_tree().process_frame

	assert_float(option.global_position.y).is_equal_approx(
		choice.get_button(0).global_position.y, 1.0
	)
