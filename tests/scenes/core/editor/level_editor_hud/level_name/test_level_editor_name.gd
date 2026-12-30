extends GdUnitTestSuite
## LevelEditorName: it shows the level's name, takes another one typed in its line, and
## asks for the levels. ARC-21.

const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const UiRootFixture := preload("res://tests/lib/ui/components/ui_root_fixture.gd")
const SCENE: PackedScene = preload(
	"res://scenes/core/editor/level_editor_hud/level_name/level_editor_name.tscn"
)

var _root: UiRoot
var _screen: FakeTouchScreen
var _part: LevelEditorName
var _typed: Array[String] = []
var _asked: Array[bool] = []


func before_test() -> void:
	_root = auto_free(UiRootFixture.make())
	add_child(_root)
	_part = SCENE.instantiate()
	_root.add_child(_part)
	_part.position = Vector2(40.0, 40.0)
	_screen = FakeTouchScreen.new(get_viewport())
	_typed = []
	_asked = []
	_part.level_name = "First tiles"
	_part.name_typed.connect(func(text: String) -> void: _typed.append(text))
	_part.levels_requested.connect(func() -> void: _asked.append(true))
	# The containers give the controls their places on the next frame.
	await get_tree().process_frame
	await get_tree().process_frame


func _tap(node: Node) -> void:
	_screen.tap(0, (node as Control).get_global_rect().get_center())


func test_it_shows_the_name_it_is_given() -> void:
	assert_str((_part.get_node("%Title") as Label).text).is_equal("First tiles")
	assert_bool(_part.is_renaming()).is_false()


func test_a_press_on_its_button_asks_for_the_levels() -> void:
	_tap(_part.get_node("%Levels"))

	assert_int(_asked.size()).is_equal(1)


func test_a_press_on_the_pencil_puts_the_line_in_place_of_the_name() -> void:
	_tap(_part.get_node("%Rename"))

	assert_bool(_part.is_renaming()).is_true()
	assert_bool((_part.get_node("%Title") as Label).visible).is_false()
	assert_str(_field().text).is_equal("First tiles")


func test_a_name_that_is_kept_is_said_with_no_space_at_its_ends() -> void:
	_part.start_renaming()

	_field().submitted.emit("  Second tiles ")

	assert_array(_typed).is_equal(["Second tiles"])
	assert_bool(_part.is_renaming()).is_false()


func test_an_empty_name_or_the_same_one_says_nothing() -> void:
	_part.start_renaming()
	_field().submitted.emit("   ")
	_part.start_renaming()
	_field().submitted.emit("First tiles")

	assert_array(_typed).is_empty()
	assert_bool(_part.is_renaming()).is_false()


func test_giving_up_brings_the_name_back_and_says_nothing() -> void:
	_part.start_renaming()

	_field().cancelled.emit()

	assert_array(_typed).is_empty()
	assert_bool((_part.get_node("%Title") as Label).visible).is_true()


func test_while_it_is_typed_a_tick_and_a_cross_take_the_place_of_its_buttons() -> void:
	_part.start_renaming()

	assert_bool((_part.get_node("%Keep") as Control).visible).is_true()
	assert_bool((_part.get_node("%GiveUp") as Control).visible).is_true()
	assert_bool((_part.get_node("%Levels") as Control).visible).is_false()


func test_a_press_on_the_tick_keeps_the_name_typed() -> void:
	_part.start_renaming()
	_field().text = "Second tiles"
	await get_tree().process_frame

	_tap(_part.get_node("%Keep"))

	assert_array(_typed).is_equal(["Second tiles"])
	assert_bool(_part.is_renaming()).is_false()


func test_a_press_on_the_cross_gives_the_name_typed_up() -> void:
	_part.start_renaming()
	_field().text = "Second tiles"
	await get_tree().process_frame

	_tap(_part.get_node("%GiveUp"))

	assert_array(_typed).is_empty()
	assert_bool(_part.is_renaming()).is_false()


func _field() -> UiTextField:
	return _part.get_node("%Field")
