extends GdUnitTestSuite
## LevelEditorLoop, the layers: they are added, removed, moved and picked as the stack asks,
## which lists them from the top while a level has them from the bottom, and the grid lies on
## the one being edited. EDIT-04, EDIT-05, ARC-24.

const LOOP: PackedScene = preload("res://scenes/core/level_editor/level_editor_loop.tscn")

var _tabs: LevelEditorTabs
var _hud: LevelEditorHud
var _layers: LevelEditorLayerStack
var _view: LevelEditorView


func before_test() -> void:
	var loop: LevelEditorLoop = auto_free(LOOP.instantiate())
	# The levels saved on this computer are not the test's.
	loop.library = LevelLibrary.new(
		PackedStringArray([LevelLibrary.SHIPPED_DIRECTORY, "user://test_level_editor_loop"])
	)
	add_child(loop)
	loop.start()
	_tabs = loop.get_node("%Tabs")
	_hud = _tabs.get_hud()
	_layers = _hud.get_layers()
	_view = loop.get_node("%View")


func test_the_lowest_layer_is_edited_first_and_the_stack_lists_it_last() -> void:
	assert_int(_tabs.get_shown().active_layer).is_equal(0)
	assert_str(_layers.get_row(_level().layers.size() - 1).title).is_equal("0")


func test_a_layer_picked_is_edited_and_the_grid_goes_to_it() -> void:
	_layers.layer_picked.emit(0)

	assert_int(_tabs.get_shown().active_layer).is_equal(_level().layers.size() - 1)
	assert_int(_view.active_layer).is_equal(_level().layers.size() - 1)


func test_a_layer_added_is_the_one_edited(
	is_above: bool, _test_parameters: Array = [[true], [false]]
) -> void:
	var count: int = _level().layers.size()

	_layers.layer_add_requested.emit(is_above)

	assert_int(_level().layers.size()).is_equal(count + 1)
	assert_int(_tabs.get_shown().active_layer).is_equal(count if is_above else 0)
	assert_bool(_level().layers[_view.active_layer].tiles.is_empty()).is_true()


## Layers are counted from the bottom, places in the stack from the top.
func test_a_layer_is_removed_from_its_place_in_the_stack() -> void:
	var removed: LevelLayer = _level().layers[1]

	_layers.layer_remove_requested.emit(_place_of(1))

	assert_int(_level().layers.size()).is_equal(10)
	assert_bool(removed in _level().layers).is_false()


## Down the stack is towards the lowest layer.
func test_a_layer_dragged_down_the_stack_goes_down_the_level() -> void:
	var moved: LevelLayer = _level().layers[5]

	_layers.layer_moved.emit(_place_of(5), 3)

	assert_object(_level().layers[2]).is_same(moved)


func test_the_grid_follows_the_layer_edited_when_one_under_it_goes_and_comes_back() -> void:
	_layers.layer_picked.emit(_place_of(3))

	_layers.layer_remove_requested.emit(_place_of(1))
	assert_int(_view.active_layer).is_equal(2)

	_hud.undo_requested.emit()
	assert_int(_view.active_layer).is_equal(3)


func test_a_full_level_takes_no_more_layers_and_the_one_edited_stays() -> void:
	while _level().layers.size() < LevelFormat.MAX_LAYERS:
		_layers.layer_add_requested.emit(true)
	_layers.layer_picked.emit(_place_of(4))

	_layers.layer_add_requested.emit(false)

	assert_int(_level().layers.size()).is_equal(LevelFormat.MAX_LAYERS)
	assert_int(_tabs.get_shown().active_layer).is_equal(4)


func _level() -> LevelData:
	return _tabs.get_shown().level


## The place in the stack of [param layer].
func _place_of(layer: int) -> int:
	return _level().layers.size() - 1 - layer
