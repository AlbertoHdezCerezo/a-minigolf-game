extends GdUnitTestSuite
## LevelEditorRampOptions: it says what the Ramp tool waits for and asks to start the
## ramp over. ARC-21.

const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const UiRootFixture := preload("res://tests/lib/ui/components/ui_root_fixture.gd")
const SCENE: PackedScene = preload(
	"res://scenes/core/editor/level_editor_hud/tool_options/level_editor_ramp_options.tscn"
)

var _part: LevelEditorRampOptions
var _asked: Array[bool] = []


func before_test() -> void:
	var root: UiRoot = auto_free(UiRootFixture.make())
	add_child(root)
	_part = SCENE.instantiate()
	root.add_child(_part)
	_part.position = Vector2(40.0, 40.0)
	_asked = []
	_part.start_over_requested.connect(func() -> void: _asked.append(true))
	# The containers give the controls their places on the next frame.
	await get_tree().process_frame
	await get_tree().process_frame


func _tap_start_over() -> void:
	var button: Control = _part.get_node("%StartOver")
	FakeTouchScreen.new(get_viewport()).tap(0, button.get_global_rect().get_center())


func test_it_says_what_the_tool_waits_for() -> void:
	_part.step_hint = "Click the edge the ramp leaves from"

	assert_str((_part.get_node("%Hint") as Label).text).is_equal(
		"Click the edge the ramp leaves from"
	)


func test_with_no_ramp_begun_there_is_nothing_to_start_over() -> void:
	_tap_start_over()

	assert_array(_asked).is_empty()


func test_with_a_ramp_begun_a_press_asks_to_start_over() -> void:
	_part.is_begun = true
	await get_tree().process_frame

	_tap_start_over()

	assert_int(_asked.size()).is_equal(1)
