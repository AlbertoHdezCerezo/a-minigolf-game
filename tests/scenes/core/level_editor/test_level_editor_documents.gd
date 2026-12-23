extends GdUnitTestSuite
## LevelEditorDocuments: it saves the level being edited, opens, starts, copies and deletes
## levels for the levels window, and asks before changes not yet saved are lost.

const TILESET: CourseTileset = preload("res://resources/core/tilesets/course_tiles.tres")
const SAVED: String = "user://test_level_editor_documents"

var _session: LevelEditorSession
var _documents: LevelEditorDocuments
var _window: LevelEditorLevelsWindow


func before_test() -> void:
	_session = LevelEditorSession.new(TILESET)
	_documents = LevelEditorDocuments.new(_session)
	_documents.store = LevelStore.new(SAVED, SAVED + "/shipped")
	_window = auto_free(LevelEditorLevelsWindow.new())
	add_child(_window)
	_documents.show_in(_window)
	_documents.store.save(_named("Bridge"))


func after_test() -> void:
	for file: String in DirAccess.get_files_at(SAVED):
		DirAccess.remove_absolute(SAVED.path_join(file))
	DirAccess.remove_absolute(SAVED)


func test_saving_writes_the_level_under_its_name_and_remembers_its_file() -> void:
	_change("Mine")

	assert_int(_documents.save()).is_equal(OK)

	assert_str(_documents.path).is_equal(SAVED + "/mine.json")
	assert_bool(_session.history.is_saved()).is_true()
	assert_str(LevelFile.read(SAVED + "/mine.json").level.name).is_equal("Mine")


func test_the_window_shows_every_level_and_opens_the_one_asked_for() -> void:
	var shown: Array[bool] = []
	_documents.window_shown.connect(func() -> void: shown.append(true))

	_documents.show_levels()
	assert_bool(_window.visible).is_true()
	assert_object(_window.find_child("bridge", true, false)).is_not_null()
	_window.open_requested.emit(SAVED + "/bridge.json")

	assert_int(shown.size()).is_equal(1)
	assert_str(_session.level.name).is_equal("Bridge")
	assert_str(_documents.path).is_equal(SAVED + "/bridge.json")
	assert_bool(_window.visible).is_false()


func test_a_file_that_is_not_a_level_is_not_opened() -> void:
	FileAccess.open(SAVED + "/broken.json", FileAccess.WRITE).store_string("{")
	var before: LevelData = _session.level
	var path: String = SAVED + "/broken.json"

	await (
		assert_error(func() -> void: assert_bool(_documents.open_file(path)).is_false())
		. is_push_error(any_string())
	)

	assert_object(_session.level).is_same(before)
	assert_str(_documents.path).is_empty()


func test_leaving_a_level_with_changes_asks_what_to_do_with_them(
	answer: StringName,
	opened: String,
	is_saved: bool,
	_test_parameters := [
		[LevelEditorLevelsWindow.SAVE, "Bridge", true],
		[LevelEditorLevelsWindow.DISCARD, "Bridge", false],
		[LevelEditorLevelsWindow.CANCEL, "Changed", false],
	]
) -> void:
	_change("Changed")

	_documents.open_level(SAVED + "/bridge.json")
	assert_bool(_window.visible).is_true()
	assert_bool(_window.is_asking()).is_true()
	assert_str((_window.find_child("Text", true, false) as Label).text).contains("“Changed”")
	assert_str(_session.level.name).is_equal("Changed")
	_window.unsaved_answered.emit(answer)

	assert_str(_session.level.name).is_equal(opened)
	assert_bool(FileAccess.file_exists(SAVED + "/changed.json")).is_equal(is_saved)


func test_a_name_another_level_has_is_not_saved_over_it_and_the_question_stays() -> void:
	var reasons: Array[String] = []
	_documents.save_failed.connect(func(reason: String) -> void: reasons.append(reason))
	_change("bridge!")

	assert_int(_documents.save()).is_equal(ERR_ALREADY_EXISTS)
	assert_array(reasons).is_equal(["another level has this name"])
	assert_bool(_session.history.is_saved()).is_false()

	_documents.new_level()
	_window.unsaved_answered.emit(LevelEditorLevelsWindow.SAVE)

	assert_bool(_window.is_asking()).is_true()
	assert_str(_session.level.name).is_equal("bridge!")
	assert_str(LevelFile.read(SAVED + "/bridge.json").level.name).is_equal("Bridge")
	_window.unsaved_answered.emit(LevelEditorLevelsWindow.CANCEL)
	assert_bool(_window.visible).is_false()


func test_an_answer_no_one_waits_for_does_nothing() -> void:
	_change("Changed")
	_documents.open_level(SAVED + "/bridge.json")
	_window.close_window()

	_window.unsaved_answered.emit(LevelEditorLevelsWindow.DISCARD)

	assert_str(_session.level.name).is_equal("Changed")


func test_a_new_level_starts_empty_under_a_name_no_level_has() -> void:
	_documents.store.save(_named("New level"))
	_documents.path = SAVED + "/bridge.json"
	_documents.show_levels()

	_window.new_requested.emit()

	assert_str(_session.level.name).is_equal("New level 2")
	assert_int(_session.level.layers[0].tiles.size()).is_equal(0)
	assert_str(_documents.path).is_empty()
	assert_bool(_window.visible).is_false()
	assert_bool(FileAccess.file_exists(SAVED + "/new_level_2.json")).is_false()


func test_levels_are_copied_and_deleted_but_not_the_one_being_edited() -> void:
	_change("Mine")
	_documents.save()
	_documents.show_levels()

	_window.duplicate_requested.emit(SAVED + "/bridge.json")
	assert_bool(FileAccess.file_exists(SAVED + "/bridge_copy.json")).is_true()
	_window.delete_requested.emit(SAVED + "/bridge.json")
	_window.delete_requested.emit(SAVED + "/mine.json")

	assert_bool(FileAccess.file_exists(SAVED + "/bridge.json")).is_false()
	assert_bool(FileAccess.file_exists(SAVED + "/mine.json")).is_true()
	assert_object(_window.find_child("bridge_copy", true, false)).is_not_null()


func test_the_card_of_the_level_being_edited_shows_it_as_it_is_now() -> void:
	_change("Mine")
	_documents.save()
	_change("Mine, renamed")

	_documents.show_levels()

	var card: Node = _window.find_child("mine", true, false)
	assert_str((card.find_child("Name", true, false) as Label).text).is_equal("Mine, renamed")
	assert_str((card.find_child("Saved", true, false) as Label).text).starts_with("Unsaved changes")
	assert_str(LevelFile.read(SAVED + "/mine.json").level.name).is_equal("Mine")


func _change(level_name: String) -> void:
	var edit: LevelEdit = _session.begin("Rename level")
	edit.set_name(level_name)
	_session.commit(edit)


func _named(level_name: String) -> LevelData:
	var level := LevelData.new()
	level.name = level_name
	level.set_tile(0, Vector2i.ZERO, LevelTile.new(&"tee"))
	return level
