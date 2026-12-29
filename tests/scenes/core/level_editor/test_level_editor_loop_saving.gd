extends GdUnitTestSuite
## LevelEditorLoop, saving: the button and the keys save the level shown in a file named after
## it, one of the game's becomes a copy on this computer, a new name takes the file with it,
## and a level that could not be saved says so and stays open. EDIT-15, EDIT-20, ARC-24.

const LOOP: PackedScene = preload("res://scenes/core/level_editor/level_editor_loop.tscn")
const SAVED: String = "user://test_level_editor_loop_saving"
const SHIPPED_LEVEL: StringName = &"tower_stair"

var _loop: LevelEditorLoop
var _tabs: LevelEditorTabs
var _hud: LevelEditorHud
var _library: LevelLibrary


func before_test() -> void:
	_library = LevelLibrary.new(PackedStringArray([LevelLibrary.SHIPPED_DIRECTORY, SAVED]))
	_loop = auto_free(LOOP.instantiate())
	_loop.library = _library
	add_child(_loop)
	_loop.start()
	_loop.has_focus = true
	_tabs = _loop.get_node("%Tabs")
	_hud = _tabs.get_hud()


func after_test() -> void:
	if DirAccess.dir_exists_absolute(SAVED):
		for file: String in DirAccess.get_files_at(SAVED):
			DirAccess.remove_absolute(SAVED.path_join(file))
		DirAccess.remove_absolute(SAVED)


func test_a_level_of_the_game_is_saved_as_a_copy_that_opens_in_its_place() -> void:
	_hud.biome_used.emit(&"coral_cliff")

	_hud.save_requested.emit()

	assert_bool(_hud.is_saved).is_true()
	assert_str(_hud.file_name).is_equal("tower_stair.json")
	assert_bool(_library.is_saved(SHIPPED_LEVEL)).is_true()
	assert_str(_saved(SHIPPED_LEVEL).biome).is_equal("coral_cliff")


func test_the_keys_save_a_new_level_with_the_name_being_typed() -> void:
	_tabs.new_requested.emit()
	var line: LineEdit = _hud.get_level_name().get_node("%Field").get_node("%Line")
	line.text = "Windmill"
	line.text_changed.emit(line.text)

	(_loop.controller as LevelEditorController).save_requested.emit()

	assert_str(_hud.file_name).is_equal("windmill.json")
	assert_str(_saved(&"windmill").name).is_equal("Windmill")
	assert_bool(_hud.is_saved).is_true()


func test_a_drag_going_on_is_saved_and_changes_no_more() -> void:
	var controller: LevelEditorController = _loop.controller
	var middle: Vector2 = get_viewport().get_visible_rect().get_center()
	_tabs.new_requested.emit()
	controller.pointer_pressed.emit(middle, false)

	controller.save_requested.emit()
	controller.pointer_moved.emit(middle + Vector2(120.0, 0.0), false)
	controller.pointer_released.emit()

	assert_bool(_hud.is_saved).is_true()
	assert_int(_saved(&"untitled").layers[0].tiles.size()).is_equal(1)


func test_two_levels_with_no_name_have_a_file_each() -> void:
	for time: int in 2:
		_tabs.new_requested.emit()
		_hud.save_requested.emit()

	assert_bool(_library.is_saved(&"untitled")).is_true()
	assert_str(_hud.file_name).is_equal("untitled_2.json")


func test_a_new_name_takes_the_file_with_it() -> void:
	_rename_and_save("Windmill")
	_rename_and_save("Lighthouse")

	assert_str(_hud.file_name).is_equal("lighthouse.json")
	assert_bool(_library.is_saved(&"windmill")).is_false()
	assert_str(_library.path_of(SHIPPED_LEVEL)).is_not_empty()


func test_a_change_after_saving_is_not_saved() -> void:
	_rename_and_save("Windmill")

	_hud.undo_requested.emit()

	assert_bool(_hud.is_saved).is_false()


func test_a_level_saved_before_it_closes_is_closed() -> void:
	var first: LevelEditorTabData = _tabs.get_shown()
	_hud.get_level_name().name_typed.emit("Windmill")

	_tabs.close_requested.emit(first, true)

	assert_bool(_library.is_saved(&"windmill")).is_true()
	assert_object(_tabs.get_shown()).is_not_same(first)


func test_a_level_that_cannot_be_saved_says_so_and_stays_open_until_it_can() -> void:
	var first: LevelEditorTabData = _tabs.get_shown()
	_hud.get_level_name().name_typed.emit("a".repeat(LevelFormat.MAX_NAME_LENGTH + 1))

	_tabs.close_requested.emit(first, true)

	assert_object(_tabs.get_shown()).is_same(first)
	assert_bool(_hud.is_saved).is_false()
	assert_str(_hud.file_name).is_equal("tower_stair.json")
	assert_str(_hud.problem).is_not_empty()

	_rename_and_save("Windmill")

	assert_bool(_hud.is_saved).is_true()
	assert_str(_hud.problem).is_empty()


func _rename_and_save(level_name: String) -> void:
	_hud.get_level_name().name_typed.emit(level_name)
	_hud.save_requested.emit()


func _saved(id: StringName) -> LevelData:
	return _library.read(id).value
