extends GdUnitTestSuite
## LevelEditorLoop and the level's file, as the real scene: the status says where the level
## is whichever way it got there, a name still being typed is the level's before another
## one is opened, and the history waits for a press.

const EDITOR: PackedScene = preload("res://scenes/core/level_editor/level_editor_loop.tscn")
const SAVED: String = "user://test_level_editor_loop_files"

var _loop: LevelEditorLoop


func before_test() -> void:
	_loop = auto_free(EDITOR.instantiate())
	# The test run keeps its window.
	_loop.window_size = Vector2i.ZERO
	_loop.documents.store = LevelStore.new(SAVED)
	_loop.biomes.library = BiomeLibrary.new([BiomeLibrary.SHIPPED_DIRECTORY, SAVED])
	add_child(_loop)
	_loop.controller.enabled = true


func after_test() -> void:
	if DirAccess.dir_exists_absolute(SAVED):
		for file: String in DirAccess.get_files_at(SAVED):
			DirAccess.remove_absolute(SAVED.path_join(file))
		DirAccess.remove_absolute(SAVED)


func test_the_status_follows_a_level_saved_opened_and_started_in_the_console() -> void:
	_loop.documents.store.save(_named("Bridge"))
	_loop.start({LevelEditorLoop.LEVEL: _named("Untitled")})
	assert_str(_status()).is_equal("Not saved yet")

	_console().line_entered.emit("save")
	assert_str(_status()).is_equal("Saved · untitled.json")

	_console().line_entered.emit("load bridge")
	assert_str(_status()).is_equal("Saved · bridge.json")

	_console().line_entered.emit("new")
	assert_str(_status()).is_equal("Not saved yet")
	assert_str(_loop.documents.path).is_empty()


func test_a_save_in_the_console_that_is_refused_shows_why_in_the_status() -> void:
	_loop.documents.store.save(_named("Bridge"))
	_loop.start({LevelEditorLoop.LEVEL: _named("Bridge")})

	_console().line_entered.emit("save")

	assert_str(_status()).is_equal("Not saved: another level has this name")


func test_a_name_still_being_typed_is_the_levels_before_another_is_opened() -> void:
	_loop.documents.store.save(_named("Bridge"))
	_loop.documents.store.save(_named("Untitled"))
	_loop.start({LevelEditorLoop.LEVEL: _named("Untitled")})
	var field: LineEdit = _hud().get_node("Top/Name")
	field.grab_focus()
	field.text = "Second hole"

	_hud().levels_requested.emit()
	_levels().open_requested.emit(SAVED + "/bridge.json")

	# The name was an edit of the level being left: the person is asked about it.
	assert_str(_loop.session.level.name).is_equal("Second hole")
	assert_bool(_levels().is_asking()).is_true()
	_levels().unsaved_answered.emit(LevelEditorLevelsWindow.DISCARD)
	assert_str(_loop.session.level.name).is_equal("Bridge")
	assert_str(field.text).is_equal("Bridge")


func test_the_history_waits_for_a_press_that_has_changed_nothing_yet() -> void:
	_loop.start({LevelEditorLoop.LEVEL: _named("Untitled")})
	_loop.add_layer(1)
	for index: int in _loop.tools.size():
		if _loop.tools[index] is LevelEditorMoveTool:
			_hud().tool_picked.emit(index)

	_press_on_the_level()
	_key(KEY_Z)

	# The undo would be taken back by the drag's next step: it waits for the release.
	assert_int(_loop.session.level.layers.size()).is_equal(2)
	_release()
	_key(KEY_Z)
	assert_int(_loop.session.level.layers.size()).is_equal(1)


func _named(level_name: String) -> LevelData:
	var level := LevelData.new()
	level.name = level_name
	level.set_tile(0, Vector2i.ZERO, LevelTile.new(&"tee"))
	return level


func _status() -> String:
	return (_hud().get_node("TopRight/Status") as Label).text


func _hud() -> LevelEditorHud:
	return _loop.get_node("%LevelEditorHud")


func _levels() -> LevelEditorLevelsWindow:
	return _loop.get_node("%LevelEditorLevelsWindow")


func _console() -> LevelEditorConsole:
	return _loop.get_node("%LevelEditorConsole")


## Presses the left button on the middle cell of the active layer.
func _press_on_the_level() -> void:
	var view: LevelEditorView = _loop.get_node("%LevelEditorView")
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_LEFT
	button.pressed = true
	button.position = view.screen_position(
		view.cell_position(Vector2i.ZERO, _loop.session.active_layer)
	)
	# In the viewport's own space: the window of a test run is stretched.
	get_viewport().push_input(button, true)


func _release() -> void:
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_LEFT
	button.pressed = false
	get_viewport().push_input(button, true)


## Presses [param keycode] with Command on a Mac, Control everywhere else.
func _key(keycode: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	event.ctrl_pressed = true
	event.meta_pressed = true
	get_viewport().push_input(event)
