extends GdUnitTestSuite
## LevelEditorViewControls: the grid, the outline of the phone and the zoom, shown as
## told and changed by the person. ARC-21.

const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const UiRootFixture := preload("res://tests/lib/ui/components/ui_root_fixture.gd")
const SCENE: PackedScene = preload(
	"res://scenes/core/editor/level_editor_hud/view_controls/level_editor_view_controls.tscn"
)

var _root: UiRoot
var _screen: FakeTouchScreen
var _part: LevelEditorViewControls
var _said: Array[Array] = []


func before_test() -> void:
	_root = auto_free(UiRootFixture.make())
	add_child(_root)
	_part = SCENE.instantiate()
	_root.add_child(_part)
	_part.position = Vector2(40.0, 40.0)
	_screen = FakeTouchScreen.new(get_viewport())
	_said = []
	_part.grid_toggled.connect(func(shown: bool) -> void: _said.append([&"grid", shown]))
	_part.phone_frame_toggled.connect(func(shown: bool) -> void: _said.append([&"phone", shown]))
	_part.zoom_changed.connect(func(zoom: float) -> void: _said.append([&"zoom", zoom]))
	# The containers give the controls their places on the next frame.
	await get_tree().process_frame
	await get_tree().process_frame


func _tap(node: Node) -> void:
	_screen.tap(0, (node as Control).get_global_rect().get_center())


func test_it_shows_what_it_is_told() -> void:
	_part.is_grid_shown = false
	_part.zoom = 2.0

	assert_bool((_part.get_node("%Grid") as UiIconButton).is_on).is_false()
	assert_bool((_part.get_node("%PhoneFrame") as UiIconButton).is_on).is_true()
	assert_float(_slider().value).is_equal(2.0)


func test_the_slider_goes_between_the_least_and_the_most_zoom() -> void:
	_part.min_zoom = 1.0
	_part.max_zoom = 4.0

	assert_float(_slider().min_value).is_equal(1.0)
	assert_float(_slider().max_value).is_equal(4.0)


func test_a_press_on_the_grid_hides_it() -> void:
	_tap(_part.get_node("%Grid"))

	assert_array(_said).is_equal([[&"grid", false]])
	assert_bool(_part.is_grid_shown).is_false()


func test_a_press_on_the_phone_hides_its_outline() -> void:
	_tap(_part.get_node("%PhoneFrame"))

	assert_array(_said).is_equal([[&"phone", false]])
	assert_bool(_part.is_phone_frame_shown).is_false()


func test_a_press_at_the_end_of_the_slider_zooms_all_the_way() -> void:
	var rect: Rect2 = _slider().get_global_rect()

	_screen.tap(0, Vector2(rect.end.x - 1.0, rect.get_center().y))

	assert_float(_part.zoom).is_equal_approx(3.0, 0.1)
	assert_str(_said[-1][0]).is_equal("zoom")


func _slider() -> UiSlider:
	return _part.get_node("%Zoom")
