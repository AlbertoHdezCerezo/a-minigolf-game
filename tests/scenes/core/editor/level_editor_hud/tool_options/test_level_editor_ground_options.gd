extends GdUnitTestSuite
## LevelEditorGroundOptions: solid ground or none, and how far down the ground goes,
## shown as told and changed by the person. ARC-21.

const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const UiRootFixture := preload("res://tests/lib/ui/components/ui_root_fixture.gd")
const SCENE: PackedScene = preload(
	"res://scenes/core/editor/level_editor_hud/tool_options/level_editor_ground_options.tscn"
)

var _screen: FakeTouchScreen
var _part: LevelEditorGroundOptions
var _said: Array[Array] = []


func before_test() -> void:
	var root: UiRoot = auto_free(UiRootFixture.make())
	add_child(root)
	_part = SCENE.instantiate()
	root.add_child(_part)
	_part.position = Vector2(40.0, 40.0)
	_screen = FakeTouchScreen.new(get_viewport())
	_said = []
	_part.solid_picked.connect(func(is_on: bool) -> void: _said.append([&"solid", is_on]))
	_part.depth_changed.connect(func(depth: int) -> void: _said.append([&"depth", depth]))
	_part.depth_settled.connect(func(is_kept: bool) -> void: _said.append([&"settled", is_kept]))
	# The containers give the controls their places on the next frame.
	await get_tree().process_frame
	await get_tree().process_frame


func test_it_shows_what_it_is_told() -> void:
	_part.is_solid = true
	_part.max_depth = 6
	_part.depth = 4

	assert_int((_part.get_node("%Kind") as UiChoice).picked_index).is_equal(1)
	assert_float(_slider().max_value).is_equal(6.0)
	assert_float(_slider().value).is_equal(4.0)
	assert_str((_part.get_node("%DepthValue") as Label).text).is_equal("4")


func test_a_press_on_solid_says_so() -> void:
	var solid: Control = (_part.get_node("%Kind") as UiChoice).get_button(1)

	_screen.tap(0, solid.get_global_rect().get_center())

	assert_array(_said).is_equal([[&"solid", true]])


func test_the_depth_is_said_in_whole_steps_and_only_when_it_changes() -> void:
	_slider().value_changed.emit(2.2)
	_slider().value_changed.emit(4.6)

	assert_array(_said).is_equal([[&"depth", 5]])
	assert_int(_part.depth).is_equal(5)


func test_the_depth_let_go_is_said() -> void:
	_slider().drag_ended.emit(false)

	assert_array(_said).is_equal([[&"settled", false]])


func test_a_depth_drag_that_is_called_off_leaves_the_depth_as_the_slider_shows() -> void:
	_part.depth = 5
	_slider().value = 2.0

	_slider().drag_ended.emit(false)

	assert_int(_part.depth).is_equal(2)
	assert_str((_part.get_node("%DepthValue") as Label).text).is_equal("2")


func test_a_depth_past_the_most_is_shown_as_the_most() -> void:
	_part.depth = 5

	_part.max_depth = 3

	assert_str((_part.get_node("%DepthValue") as Label).text).is_equal("3")


func _slider() -> UiSlider:
	return _part.get_node("%Depth")
