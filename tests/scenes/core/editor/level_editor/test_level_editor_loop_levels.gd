extends GdUnitTestSuite
## LevelEditorLoop, the window of the levels: the button and the keys open it, a level picked
## there opens in a tab or shows the tab it has, and the editor's keys are quiet under it.
## EDIT-18, EDIT-20, ARC-24.

const LOOP: PackedScene = preload("res://scenes/core/editor/level_editor/level_editor_loop.tscn")
const SAVED: String = "user://test_level_editor_loop_levels"
const SHIPPED_HOLE: StringName = &"tower_stair"

var _loop: LevelEditorLoop
var _tabs: LevelEditorTabs
var _window: LevelEditorLevelsWindow
var _browser: UiBrowserPanel


func before_test() -> void:
	_loop = auto_free(LOOP.instantiate())
	_loop.library = HoleLibrary.new(PackedStringArray([HoleLibrary.SHIPPED_DIRECTORY, SAVED]))
	var level := HoleData.new()
	level.name = "Moon Pond"
	_loop.library.save(&"moon_pond", level)
	add_child(_loop)
	_loop.start()
	_loop.has_focus = true
	_tabs = _loop.get_node("%Tabs")
	_window = _tabs.get_levels_window()
	_browser = _window.get_node("%Browser")


func after_test() -> void:
	for file: String in DirAccess.get_files_at(SAVED):
		DirAccess.remove_absolute(SAVED.path_join(file))
	DirAccess.remove_absolute(SAVED)


func test_the_button_opens_the_window_on_the_level_shown() -> void:
	_tabs.get_hud().get_level_name().levels_requested.emit()

	assert_bool(_window.is_open()).is_true()
	assert_str(_browser.status.picked_id).is_equal(SHIPPED_HOLE)


func test_the_keys_open_it_and_an_open_level_with_changes_is_marked() -> void:
	_tabs.get_hud().biome_used.emit(&"coral_cliff")

	_press(KEY_O)

	assert_bool(_window.is_open()).is_true()
	assert_bool(_item(SHIPPED_HOLE).is_changed).is_true()
	assert_bool(_item(&"moon_pond").is_changed).is_false()


func test_a_level_picked_opens_in_a_tab_and_one_already_open_shows_its_own() -> void:
	_window.level_requested.emit(&"moon_pond")
	assert_str(_tabs.get_shown().file_name).is_equal("moon_pond.json")
	assert_int(_tabs.get_open_tabs().size()).is_equal(2)

	_window.level_requested.emit(SHIPPED_HOLE)

	assert_str(_tabs.get_shown().file_name).is_equal("tower_stair.json")
	assert_int(_tabs.get_open_tabs().size()).is_equal(2)


func test_the_card_for_a_new_level_opens_an_empty_one() -> void:
	_window.new_requested.emit()

	assert_str(_tabs.get_shown().file_name).is_empty()
	assert_int(_tabs.get_open_tabs().size()).is_equal(2)


func test_under_the_window_the_keys_of_the_editor_do_nothing() -> void:
	var hole: HoleData = _tabs.get_shown().hole
	var before: StringName = hole.biome
	_tabs.get_hud().biome_used.emit(&"coral_cliff")
	_press(KEY_O)

	_press(KEY_Z)
	assert_str(hole.biome).is_equal("coral_cliff")

	_window.close()
	_press(KEY_Z)
	assert_str(hole.biome).is_equal(before)


func _item(id: StringName) -> UiBrowserItem:
	for item: UiBrowserItem in _browser.items:
		if item.id == id:
			return item
	return null


## Presses [param keycode] with Command on a Mac and Control elsewhere.
func _press(keycode: Key) -> void:
	var key := InputEventKey.new()
	key.keycode = keycode
	key.command_or_control_autoremap = true
	key.pressed = true
	get_viewport().push_input(key)
