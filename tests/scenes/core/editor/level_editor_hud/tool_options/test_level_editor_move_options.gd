extends GdUnitTestSuite
## LevelEditorMoveOptions: it asks to centre the level and counts the tiles outside the
## frame. ARC-21.

const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const UiRootFixture := preload("res://tests/lib/ui/components/ui_root_fixture.gd")
const SCENE: PackedScene = preload(
	"res://scenes/core/editor/level_editor_hud/tool_options/level_editor_move_options.tscn"
)

var _part: LevelEditorMoveOptions


func before_test() -> void:
	var root: UiRoot = auto_free(UiRootFixture.make())
	add_child(root)
	_part = SCENE.instantiate()
	root.add_child(_part)
	_part.position = Vector2(40.0, 40.0)
	# The containers give the controls their places on the next frame.
	await get_tree().process_frame
	await get_tree().process_frame


func test_a_press_on_its_button_asks_to_centre_the_level() -> void:
	var asked: Array[bool] = []
	_part.centre_requested.connect(func() -> void: asked.append(true))
	var centre: Control = _part.get_node("%Centre")

	FakeTouchScreen.new(get_viewport()).tap(0, centre.get_global_rect().get_center())

	assert_int(asked.size()).is_equal(1)


func test_with_every_tile_in_the_frame_it_counts_none() -> void:
	assert_bool(_chip().visible).is_false()


func test_it_counts_the_tiles_outside_the_frame() -> void:
	_part.outside_count = 1
	assert_str(_chip().text).is_equal("1 tile outside")

	_part.outside_count = 3
	assert_str(_chip().text).is_equal("3 tiles outside")
	assert_bool(_chip().visible).is_true()


func _chip() -> UiChip:
	return _part.get_node("%Outside")
