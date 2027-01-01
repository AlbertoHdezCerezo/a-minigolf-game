extends GdUnitTestSuite
## LevelEditorLoop, the hints of the layers: the buttons show and hide them in the view, and
## the editor remembers them the next time it opens. EDIT-05, ARC-24.

const LOOP: PackedScene = preload("res://scenes/core/editor/level_editor/level_editor_loop.tscn")
const DIRECTORY: String = "user://test_level_editor_loop_hints"
const HINTS: String = DIRECTORY + "/hints.json"


func after_test() -> void:
	DirAccess.remove_absolute(HINTS)
	DirAccess.remove_absolute(DIRECTORY)


func test_every_hint_shows_the_first_time() -> void:
	var view: LevelEditorView = _open().get_node("%View")

	assert_bool((view.get_node("%Numbers") as Node3D).visible).is_true()
	assert_bool((view.get_node("%Grid") as LevelEditorGrid).is_glass_shown).is_true()


func test_a_hint_turned_off_hides_and_stays_off_the_next_time() -> void:
	var loop: LevelEditorLoop = _open()
	_hints_of(loop).are_layers_numbered = false
	assert_bool((loop.get_node("%View/%Numbers") as Node3D).visible).is_false()

	var next: LevelEditorLoop = _open()

	assert_bool(_hints_of(next).are_layers_numbered).is_false()
	assert_bool((next.get_node("%View/%Numbers") as Node3D).visible).is_false()


func _open() -> LevelEditorLoop:
	var loop: LevelEditorLoop = auto_free(LOOP.instantiate())
	loop.library = HoleLibrary.new(PackedStringArray([HoleLibrary.SHIPPED_DIRECTORY, DIRECTORY]))
	loop.hints_path = HINTS
	add_child(loop)
	loop.start()
	return loop


func _hints_of(loop: LevelEditorLoop) -> LevelEditorLayerHints:
	return (loop.get_node("%Tabs") as LevelEditorTabs).get_hud().get_layer_hints().hints
