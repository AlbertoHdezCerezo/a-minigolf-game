extends GdUnitTestSuite
## LevelEditorAreaOptions: drawing or erasing, and the walls round what is drawn, shown as
## told and changed by the person. ARC-21.

const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const UiRootFixture := preload("res://tests/lib/ui/components/ui_root_fixture.gd")
const SCENE: PackedScene = preload(
	"res://scenes/core/editor/level_editor_hud/tool_options/level_editor_area_options.tscn"
)

var _screen: FakeTouchScreen
var _part: LevelEditorAreaOptions
var _said: Array[Array] = []


func before_test() -> void:
	var root: UiRoot = auto_free(UiRootFixture.make())
	add_child(root)
	_part = SCENE.instantiate()
	root.add_child(_part)
	_part.position = Vector2(40.0, 40.0)
	_screen = FakeTouchScreen.new(get_viewport())
	_said = []
	_part.erasing_picked.connect(func(is_on: bool) -> void: _said.append([&"erasing", is_on]))
	_part.walls_toggled.connect(func(is_on: bool) -> void: _said.append([&"walls", is_on]))
	# The containers give the controls their places on the next frame.
	await get_tree().process_frame
	await get_tree().process_frame


func _tap(control: Control) -> void:
	_screen.tap(0, control.get_global_rect().get_center())


func test_it_shows_what_it_is_told() -> void:
	_part.is_erasing = true
	_part.has_walls = false

	assert_int(_mode().picked_index).is_equal(1)
	assert_bool(_walls().is_on).is_false()


func test_a_press_on_erase_says_so() -> void:
	_tap(_mode().get_button(1))

	assert_array(_said).is_equal([[&"erasing", true]])
	assert_bool(_part.is_erasing).is_true()


func test_a_press_on_the_walls_turns_them_off() -> void:
	_tap(_walls())

	assert_array(_said).is_equal([[&"walls", false]])
	assert_bool(_part.has_walls).is_false()


func test_while_it_erases_the_walls_take_no_press() -> void:
	_part.is_erasing = true

	_tap(_walls())

	assert_array(_said).is_empty()
	assert_bool(_part.has_walls).is_true()


func _mode() -> UiChoice:
	return _part.get_node("%Mode")


func _walls() -> UiButton:
	return _part.get_node("%Walls")
