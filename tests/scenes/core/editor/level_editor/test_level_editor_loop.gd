extends GdUnitTestSuite
## LevelEditorLoop: it opens with the level file it is given, in a tab, and changes the level
## shown as the HUD asks, its name and its biome, each as one step to undo and redo from the
## buttons or the keys. Every level open has its own history and layer to edit,
## the editor always has a level, and none with changes is closed without being asked to.
## EDIT-01, EDIT-03, EDIT-19, EDIT-20, ARC-24.

const LOOP: PackedScene = preload("res://scenes/core/editor/level_editor/level_editor_loop.tscn")

var _loop: LevelEditorLoop
var _tabs: LevelEditorTabs
var _hud: LevelEditorHud
var _layers: LevelEditorLayerStack
var _view: LevelEditorView


func before_test() -> void:
	_loop = auto_free(LOOP.instantiate())
	# The levels saved on this computer are not the test's.
	_loop.library = HoleLibrary.new(
		PackedStringArray([HoleLibrary.SHIPPED_DIRECTORY, "user://test_level_editor_loop"])
	)
	add_child(_loop)
	_loop.start()
	_loop.has_focus = true
	_tabs = _loop.get_node("%Tabs")
	_hud = _tabs.get_hud()
	_layers = _hud.get_layers()
	_view = _loop.get_node("%View")


func test_it_opens_with_its_level_saved_and_nothing_to_undo() -> void:
	assert_str(_hud.file_name).is_equal("tower_stair.json")
	assert_str(_hud.get_level_name().level_name).is_equal(_hole().name)
	assert_str(_hud.biome_id).is_equal(_hole().biome)
	assert_bool(_hud.is_saved).is_true()
	assert_bool(_hud.can_undo or _hud.can_redo).is_false()
	assert_bool(_view.get_build().playing_bounds.has_surface()).is_true()


func test_the_place_around_the_level_is_that_of_its_biome() -> void:
	var biome: Biome = _view.get_node("%Biome")

	assert_object(biome.config).is_same(_hud.get_biomes_panel().get_level_biome())
	assert_that(_tabs.background).is_equal(biome.config.sky.center_color)


## As in the game.
func test_a_level_with_no_biome_shows_the_default_one() -> void:
	_hud.biome_used.emit(&"coral_cliff")

	_hud.biome_used.emit(&"")

	assert_str(_hud.biome_id).is_equal(BiomeLibrary.DEFAULT)
	assert_str(_hole().biome).is_empty()


func test_the_grid_button_hides_the_lines_and_brings_them_back() -> void:
	var grid: LevelEditorGrid = _view.get_node("%Grid")
	var button: UiIconButton = _hud.get_view_controls().get_node("%Grid")

	button.is_on = false
	button.pressed.emit()
	assert_bool(grid.are_lines_shown).is_false()

	button.is_on = true
	button.pressed.emit()
	assert_bool(grid.are_lines_shown).is_true()


func test_a_name_typed_renames_the_level_and_the_undo_button_takes_it_back() -> void:
	var before: String = _hole().name
	_hud.get_level_name().name_typed.emit("Windmill")

	assert_str(_hole().name).is_equal("Windmill")
	assert_str(_hud.get_level_name().level_name).is_equal("Windmill")
	assert_bool(_hud.is_saved).is_false()
	assert_bool(_hud.can_undo).is_true()

	_hud.undo_requested.emit()

	assert_str(_hole().name).is_equal(before)
	assert_bool(_hud.can_undo).is_false()
	assert_bool(_hud.can_redo).is_true()

	_hud.redo_requested.emit()

	assert_str(_hud.get_level_name().level_name).is_equal("Windmill")


func test_the_keys_undo_and_redo_too() -> void:
	var before: String = _hole().name
	var controller: LevelEditorController = _loop.controller
	_hud.get_level_name().name_typed.emit("Windmill")

	controller.undo_requested.emit()
	assert_str(_hole().name).is_equal(before)

	controller.redo_requested.emit()
	assert_str(_hole().name).is_equal("Windmill")


func test_a_biome_used_is_the_levels_and_undo_shows_the_one_before() -> void:
	var before: StringName = _hole().biome
	var other: StringName = &"coral_cliff"

	_hud.get_biomes_panel().biome_used.emit(other)
	assert_str(_hole().biome).is_equal(other)
	assert_str(_hud.biome_id).is_equal(other)

	_hud.undo_requested.emit()
	assert_str(_hole().biome).is_equal(before)
	assert_str(_hud.biome_id).is_equal(before)


func test_a_change_that_changes_nothing_leaves_the_level_saved() -> void:
	_hud.get_level_name().name_typed.emit(_hole().name)

	assert_bool(_hud.is_saved).is_true()
	assert_bool(_hud.can_undo).is_false()


func test_a_new_level_is_empty_not_saved_and_its_name_ready_to_type() -> void:
	_tabs.new_requested.emit()

	assert_bool(_hole().layers[0].tiles.is_empty()).is_true()
	assert_str(_hole().biome).is_equal(BiomeLibrary.DEFAULT)
	assert_bool(_hud.is_saved).is_false()
	assert_bool(_hud.get_level_name().is_renaming()).is_true()


func test_each_level_has_its_own_history_and_layer_to_edit() -> void:
	var first: LevelEditorTabData = _tabs.get_shown()
	_layers.layer_picked.emit(0)
	_hud.get_level_name().name_typed.emit("Windmill")
	_tabs.new_requested.emit()

	assert_bool(_hud.can_undo).is_false()
	assert_int(_view.active_layer).is_equal(0)

	_tabs.open(first)

	assert_bool(_hud.can_undo).is_true()
	assert_int(_view.active_layer).is_equal(first.hole.layers.size() - 1)


func test_closing_the_last_level_opens_a_new_one() -> void:
	var first: LevelEditorTabData = _tabs.get_shown()

	_tabs.close_requested.emit(first, false)

	assert_object(_tabs.get_shown()).is_not_null()
	assert_object(_tabs.get_shown()).is_not_same(first)


func test_a_file_that_is_no_level_is_refused_with_an_error() -> void:
	var first: LevelEditorTabData = _tabs.get_shown()

	await (assert_error(func() -> void: _loop.open_hole(&"nowhere")).is_push_error(any_string()))

	assert_object(_tabs.get_shown()).is_same(first)


func test_with_no_level_to_open_it_starts_a_new_one() -> void:
	var loop: LevelEditorLoop = auto_free(LOOP.instantiate())
	loop.hole_id = &"nowhere"
	add_child(loop)

	await assert_error(loop.start).is_push_error(any_string())

	assert_object((loop.get_node("%Tabs") as LevelEditorTabs).get_shown()).is_not_null()


## A closed level keeps no history: it can be large.
func test_a_level_closed_is_forgotten() -> void:
	var closed: WeakRef = weakref(_tabs.get_shown())

	_tabs.close_requested.emit(_tabs.get_shown(), false)
	await get_tree().process_frame

	assert_object(closed.get_ref()).is_null()


func _hole() -> HoleData:
	return _tabs.get_shown().hole
