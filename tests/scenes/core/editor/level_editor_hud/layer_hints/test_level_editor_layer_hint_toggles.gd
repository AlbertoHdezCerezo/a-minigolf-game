extends GdUnitTestSuite
## LevelEditorLayerHintToggles: a button for each hint shows whether it is on, and a press
## turns it on or off. EDIT-05, ARC-21.

const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const UiRootFixture := preload("res://tests/lib/ui/components/ui_root_fixture.gd")
const SCENE: PackedScene = preload(
	"res://scenes/core/editor/level_editor_hud/layer_hints/level_editor_layer_hint_toggles.tscn"
)

var _toggles: LevelEditorLayerHintToggles
var _hints: LevelEditorLayerHints


func before_test() -> void:
	var root: UiRoot = auto_free(UiRootFixture.make())
	add_child(root)
	_toggles = SCENE.instantiate()
	root.add_child(_toggles)
	_hints = LevelEditorLayerHints.new()
	_toggles.hints = _hints
	# The container gives the buttons their places on the next frame.
	await get_tree().process_frame
	await get_tree().process_frame


func test_a_button_shows_whether_its_hint_is_on(
	button: int,
	hint: StringName,
	tip: String,
	_test_parameters: Array = [
		[0, &"is_active_layer_highlighted", "editor.layers.highlight"],
		[1, &"are_layers_numbered", "editor.layers.numbers"],
		[2, &"are_layers_below_set_apart", "editor.layers.set_apart"],
		[3, &"is_placement_height_shown", "editor.layers.height"],
	]
) -> void:
	assert_str(_button(button).hint).is_equal(tip)
	assert_bool(_button(button).is_on).is_true()

	_hints.set(hint, false)

	assert_bool(_button(button).is_on).is_false()


func test_a_press_turns_its_hint_off_and_on_again(
	button: int,
	hint: StringName,
	_test_parameters: Array = [
		[0, &"is_active_layer_highlighted"],
		[1, &"are_layers_numbered"],
		[2, &"are_layers_below_set_apart"],
		[3, &"is_placement_height_shown"],
	]
) -> void:
	var screen := FakeTouchScreen.new(get_viewport())
	var place: Vector2 = _button(button).get_global_rect().get_center()

	screen.tap(0, place)
	assert_bool(_hints.get(hint)).is_false()

	screen.tap(0, place)
	assert_bool(_hints.get(hint)).is_true()


func _button(index: int) -> UiPressable:
	return (_toggles.get_node("%Toolbar") as UiToolbar).get_button(index)
