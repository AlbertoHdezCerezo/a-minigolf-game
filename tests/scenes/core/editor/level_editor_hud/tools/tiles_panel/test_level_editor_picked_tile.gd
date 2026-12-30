extends GdUnitTestSuite
## LevelEditorPickedTile: the picture of the tile the draw tile tool places, drawn live and
## turned, with its name as a tip and the tool's keys under it. A press on it asks for the
## tiles. EDIT-08, TILE-07, ARC-21.

const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const UiRootFixture := preload("res://tests/lib/ui/components/ui_root_fixture.gd")
const SCENE: PackedScene = preload(
	"res://scenes/core/editor/level_editor_hud/tools/tiles_panel/level_editor_picked_tile.tscn"
)
const LIBRARY: CourseTileLibrary = preload("res://resources/core/tile_libraries/course_tiles.tres")

var _screen: FakeTouchScreen
var _root: UiRoot
var _picked: LevelEditorPickedTile


func before_test() -> void:
	_root = auto_free(UiRootFixture.make())
	add_child(_root)
	_picked = SCENE.instantiate()
	_root.add_child(_picked)
	_picked.position = Vector2(40.0, 40.0)
	_screen = FakeTouchScreen.new(get_viewport())
	# The containers give the controls their places on the next frame.
	await get_tree().process_frame
	await get_tree().process_frame


func _shortcut(key: String, words: String, action: StringName) -> UiShortcut:
	var shortcut := UiShortcut.new()
	shortcut.key = key
	shortcut.words = words
	shortcut.action = action
	return shortcut


func test_its_picture_is_drawn_by_its_preview_of_the_tile_it_is_given() -> void:
	var tile: CourseTile = LIBRARY.find(&"gate")

	_picked.tile = tile

	assert_object(_picked.get_preview().tile).is_same(tile)
	assert_object(_picked.get_thumbnail().picture).is_same(_picked.get_preview().get_texture())


func test_its_tip_is_the_name_of_the_tile() -> void:
	_picked.tile = LIBRARY.find(&"gate")

	assert_str(_picked.get_thumbnail().hint).is_equal("tile.gate.name")


func test_with_no_tile_its_tip_asks_for_one() -> void:
	_picked.tile = LIBRARY.find(&"gate")

	_picked.tile = null

	assert_object(_picked.get_preview().tile).is_null()
	assert_str(_picked.get_thumbnail().hint).is_equal(LevelEditorPickedTile.NO_TILE_HINT)


func test_the_tile_is_drawn_turned_as_it_is_told() -> void:
	_picked.tile = LIBRARY.find(&"ramp_long")

	_picked.quarter_turns = 2

	assert_int(_picked.get_preview().quarter_turns).is_equal(2)


func test_a_tile_given_again_is_not_baked_again() -> void:
	var tile: CourseTile = LIBRARY.find(&"gate")
	_picked.tile = tile
	var build: HoleBuild = _picked.get_preview().get_build()

	_picked.tile = tile

	assert_object(_picked.get_preview().get_build()).is_same(build)


func test_a_press_on_the_picture_asks_for_the_tiles() -> void:
	var presses: Array[bool] = []
	_picked.pressed.connect(func() -> void: presses.append(true))

	_screen.tap(0, _picked.get_thumbnail().get_global_rect().get_center())

	assert_int(presses.size()).is_equal(1)


func test_it_lists_its_shortcuts_and_lights_the_held_ones() -> void:
	_picked.shortcuts = [_shortcut("Shift", "Erase", &"erase"), _shortcut("R", "Turn", &"turn")]

	_picked.held_actions = [&"erase"]

	assert_str(_picked.get_key(0).key).is_equal("Shift")
	assert_bool(_picked.get_key(0).is_lit).is_true()
	assert_bool(_picked.get_key(1).is_lit).is_false()
