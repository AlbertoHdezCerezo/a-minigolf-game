extends GdUnitTestSuite
## LevelEditorView: it shows a level baked as the game bakes it, bakes it again once a frame
## however often it changed, keeps the view still while it is edited, frames an empty level by
## the grid, lays the grid on the layer being edited and greys out the others. EDIT-01,
## EDIT-02, EDIT-05, ARC-24.

const VIEW: PackedScene = preload("res://scenes/core/editor/level_editor/level_editor_view.tscn")
const FLOOR: StringName = &"floor"

var _view: LevelEditorView
var _hole: HoleData
var _camera: Camera3D


func before_test() -> void:
	_view = auto_free(VIEW.instantiate())
	add_child(_view)
	_camera = _view.get_node("%CameraRig").get_node("%Camera3D")
	_hole = HoleData.new()
	_hole.set_tile(0, Vector2i.ZERO, HoleTile.new(FLOOR))


func test_a_level_opened_shows_at_once() -> void:
	_view.open(_hole)

	assert_bool(_view.get_build().playing_bounds.has_surface()).is_true()


func test_a_level_opened_takes_the_place_of_the_one_before() -> void:
	_view.open(_hole)
	var before: HoleBuild = _view.get_build()

	_view.open(HoleData.new())

	assert_object(_view.get_build()).is_not_same(before)
	assert_bool(before.is_queued_for_deletion()).is_true()


func test_many_changes_in_a_frame_are_baked_once_and_all_show() -> void:
	_view.open(_hole)
	var before: HoleBuild = _view.get_build()
	var width: float = before.playing_bounds.size.x
	var added: Array[Node] = []
	_view.child_entered_tree.connect(func(child: Node) -> void: added.append(child))

	for x: int in range(1, 4):
		_hole.set_tile(0, Vector2i(x, 0), HoleTile.new(FLOOR))
		_view.refresh()
	assert_object(_view.get_build()).is_same(before)
	await get_tree().process_frame

	assert_int(added.size()).is_equal(1)
	assert_float(_view.get_build().playing_bounds.size.x).is_greater(width * 2.0)


func test_the_view_stays_still_while_the_level_is_edited() -> void:
	_view.open(_hole)
	var size: float = _camera.size
	var place: Transform3D = _camera.global_transform

	_hole.set_tile(0, Vector2i(6, 0), HoleTile.new(FLOOR))
	_view.refresh()
	await get_tree().process_frame

	assert_float(_camera.size).is_equal(size)
	assert_that(_camera.global_transform).is_equal(place)


func test_an_empty_level_is_framed_by_the_area_of_the_grid() -> void:
	var grid: LevelEditorGrid = _view.get_node("%Grid")

	_view.open(HoleData.new())

	var tile_size: float = LevelEditorView.TILES.grid.tile_size
	assert_float(_camera.size).is_greater(grid.area.size.y * tile_size)


func test_the_grid_lies_on_the_layer_being_edited() -> void:
	_view.active_layer = 2

	assert_int((_view.get_node("%Grid") as LevelEditorGrid).layer).is_equal(2)


func test_the_layer_being_edited_is_in_focus_in_a_level_opened_later() -> void:
	_view.active_layer = 2

	_view.open(_hole)

	assert_float(_focused_layer()).is_equal(2.0)


func test_the_focus_goes_to_the_layer_picked() -> void:
	_view.open(_hole)

	_view.active_layer = 1

	assert_float(_focused_layer()).is_equal(1.0)


func test_the_focus_stays_when_the_level_is_baked_again() -> void:
	_view.open(_hole)
	_view.active_layer = 1

	_view.refresh()
	await get_tree().process_frame

	assert_float(_focused_layer()).is_equal(1.0)


func test_the_biome_is_shown_around_the_level() -> void:
	var biome := BiomeConfig.new()

	_view.show_biome(biome)

	assert_object((_view.get_node("%Biome") as Biome).config).is_same(biome)


## The layer the shaders of the level's floor show in its colours.
func _focused_layer() -> float:
	var floor_mesh: MeshInstance3D = _view.get_build().get_node(^"Floor")
	return floor_mesh.get_instance_shader_parameter(&"focused_layer")
