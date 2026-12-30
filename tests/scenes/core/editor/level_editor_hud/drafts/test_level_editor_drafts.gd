extends GdUnitTestSuite
## LevelEditorDrafts: a change starts a draft of what is in a file, which stays as it is
## until the draft is saved, and is dropped when it is given up, deleted or changed back.
## EDIT-13, ARC-22.

const SHIPPED: String = "user://test_level_editor_drafts/shipped"
const SAVED: String = "user://test_level_editor_drafts/saved"
const FLAG: StringName = &"palette/flag_color"

var _library: FileLibrary
var _status: LevelEditorDraftsStatus
var _drafts: LevelEditorDrafts


func before_test() -> void:
	_put(SHIPPED, &"moon", "Moon")
	_put(SAVED, &"dusk", "Dusk")
	_library = FileLibrary.new(ColourPalette.store, PackedStringArray([SHIPPED, SAVED]))
	_status = LevelEditorDraftsStatus.new()
	_drafts = LevelEditorDrafts.new()
	_drafts.status = _status
	_drafts.library = _library
	_drafts.refresh()


func after_test() -> void:
	for folder: String in [SHIPPED, SAVED]:
		if DirAccess.dir_exists_absolute(folder):
			for file: String in DirAccess.get_files_at(folder):
				DirAccess.remove_absolute(folder.path_join(file))
			DirAccess.remove_absolute(folder)
	DirAccess.remove_absolute(SHIPPED.get_base_dir())


func test_a_change_shows_and_the_file_stays_as_it_is() -> void:
	_paint(&"dusk", Color.RED)

	assert_bool(_drafts.is_changed(&"dusk")).is_true()
	assert_int(_drafts.count_changes(&"dusk")).is_equal(1)
	assert_that(_flag(_drafts.shown(&"dusk"))).is_equal(Color.RED)
	assert_that(_flag(_drafts.kept(&"dusk"))).is_equal(Color.BLACK)


func test_one_changed_back_has_no_changes_left() -> void:
	_paint(&"dusk", Color.RED)
	_drafts.rename(&"dusk", "Dawn")

	_paint(&"dusk", Color.BLACK)
	assert_bool(_drafts.is_changed(&"dusk")).is_true()

	_drafts.rename(&"dusk", "Dusk")
	assert_bool(_drafts.is_changed(&"dusk")).is_false()


func test_a_change_too_small_for_the_file_is_no_change() -> void:
	_paint(&"dusk", Color(0.0001, 0.0, 0.0))

	assert_bool(_drafts.is_changed(&"dusk")).is_false()


func test_its_status_lets_go_of_it_once_it_is_gone() -> void:
	_drafts = null

	assert_array(_status.changed.get_connections()).is_empty()


func test_a_change_to_one_that_is_not_there_does_nothing() -> void:
	_drafts.rename(&"nowhere", "Nowhere")

	assert_array(_drafts.ids()).is_equal([&"dusk", &"moon"])


func test_a_saved_draft_is_what_is_in_the_file() -> void:
	_paint(&"dusk", Color.RED)

	_drafts.save(&"dusk")

	assert_bool(_drafts.is_changed(&"dusk")).is_false()
	assert_that(_flag(_drafts.kept(&"dusk"))).is_equal(Color.RED)
	assert_that(_flag(_library.read(&"dusk").value)).is_equal(Color.RED)


func test_a_draft_that_cannot_be_saved_stays_and_says_why() -> void:
	_drafts.rename(&"dusk", "a".repeat(TextFormat.MAX_NAME_LENGTH + 1))

	_drafts.save(&"dusk")

	assert_bool(_drafts.is_changed(&"dusk")).is_true()
	assert_str(_drafts.problem_of(&"dusk")).contains(error_string(ERR_INVALID_DATA))
	assert_str(_drafts.problem_of(&"moon")).is_empty()


func test_a_draft_given_up_leaves_what_is_in_the_file() -> void:
	_status.picked_id = &"dusk"
	_paint(&"dusk", Color.RED)

	_drafts.discard(&"dusk")

	assert_that(_flag(_drafts.shown(&"dusk"))).is_equal(Color.BLACK)
	assert_str(_status.picked_id).is_equal("dusk")


func test_a_copy_is_picked_and_has_the_changes_not_saved_and_no_file() -> void:
	_paint(&"moon", Color.RED)

	_drafts.copy(&"moon", "New")

	assert_str(_status.picked_id).is_equal("moon_copy")
	assert_array(_drafts.ids()).is_equal([&"dusk", &"moon", &"moon_copy"])
	assert_that(_flag(_drafts.shown(&"moon_copy"))).is_equal(Color.RED)
	assert_bool(_library.has(&"moon_copy")).is_false()


func test_a_second_new_one_of_the_same_name_has_an_id_of_its_own() -> void:
	_drafts.copy(&"moon", "New")
	_drafts.copy(&"moon", "New")

	assert_array(_status.drafts.keys()).is_equal([&"moon_copy", &"moon_copy_2"])


func test_one_never_saved_is_gone_when_given_up_or_deleted(
	leave: Callable,
	_test_parameters := [
		[func(drafts: LevelEditorDrafts) -> void: drafts.discard(&"moon_copy")],
		[func(drafts: LevelEditorDrafts) -> void: drafts.delete(&"moon_copy")],
	]
) -> void:
	_drafts.copy(&"moon", "New")

	leave.call(_drafts)

	assert_array(_drafts.ids()).is_equal([&"dusk", &"moon"])
	assert_str(_status.picked_id).is_empty()


func test_one_deleted_goes_with_its_file_and_its_changes() -> void:
	_status.picked_id = &"dusk"
	_paint(&"dusk", Color.RED)

	_drafts.delete(&"dusk")

	assert_array(_drafts.ids()).is_equal([&"moon"])
	assert_bool(_library.is_saved(&"dusk")).is_false()
	assert_str(_status.picked_id).is_empty()


func test_one_of_the_game_can_be_deleted_only_once_saved_over_and_comes_back() -> void:
	assert_bool(_drafts.can_delete(&"moon")).is_false()
	_paint(&"moon", Color.RED)
	_drafts.save(&"moon")
	assert_bool(_drafts.can_delete(&"moon")).is_true()

	_drafts.delete(&"moon")

	assert_that(_flag(_drafts.shown(&"moon"))).is_equal(Color.BLACK)


func test_it_announces_a_change_and_a_problem() -> void:
	var announced: Array[bool] = []
	_drafts.changed.connect(func() -> void: announced.append(true))

	_drafts.rename(&"dusk", "a".repeat(TextFormat.MAX_NAME_LENGTH + 1))
	assert_int(announced.size()).is_equal(1)

	_drafts.save(&"dusk")
	assert_int(announced.size()).is_equal(2)


func _paint(id: StringName, colour: Color) -> void:
	_drafts.change(id, func(palette: ColourPalette) -> void: palette.colours[FLAG] = colour)


func _flag(of: Variant) -> Color:
	var palette: ColourPalette = of
	return palette.colours[FLAG]


func _put(folder: String, id: StringName, title: String) -> void:
	var palette := ColourPalette.new()
	palette.resource_name = title
	palette.colours = {FLAG: Color.BLACK}
	FileLibrary.new(ColourPalette.store, PackedStringArray([folder])).save(id, palette)
