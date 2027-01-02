extends GdUnitTestSuite
## LevelEditorView, the cursor: it shows the next tile where the layer is empty and marks the
## tile where there is one, over what is below it, and keeps up with the level. EDIT-02,
## EDIT-04, EDIT-05.

const VIEW: PackedScene = preload("res://scenes/core/editor/level_editor/level_editor_view.tscn")
const FLOOR: StringName = &"floor"

var _view: LevelEditorView
var _hole: HoleData


func before_test() -> void:
	_view = auto_free(VIEW.instantiate())
	add_child(_view)
	_hole = HoleData.new()
	_hole.set_tile(0, Vector2i.ZERO, HoleTile.new(FLOOR))


func test_the_cursor_shows_the_next_tile_where_the_layer_is_empty() -> void:
	_hole.add_layer(1)
	_view.open(_hole)
	_view.active_layer = 1

	_view.point_at(Vector2i.ZERO, null, HoleTile.new(FLOOR))

	assert_bool(_cursor_part(^"%Outline").visible).is_true()
	assert_float(_cursor_part(^"%Outline").position.y).is_greater(0.06)


func test_the_cursor_marks_the_tile_it_is_over() -> void:
	_view.open(_hole)
	var over := PlacedTile.new(
		LevelEditorView.TILES.find(FLOOR),
		HoleTile.new(FLOOR),
		Vector2i.ZERO,
		0,
		LevelEditorView.TILES.grid
	)

	_view.point_at(Vector2i.ZERO, over, HoleTile.new(FLOOR))

	assert_bool(_cursor_part(^"%Taken").visible).is_true()
	assert_bool(_cursor_part(^"%Outline").visible).is_false()


func test_the_cursor_follows_a_change_to_what_is_below_it() -> void:
	_hole.add_layer(1)
	_hole.add_layer(2)
	_view.open(_hole)
	_view.active_layer = 2
	_view.point_at(Vector2i.ZERO, null, HoleTile.new(FLOOR))
	var footprint: Node3D = _cursor_part(^"%Footprints").get_child(0)

	_hole.set_tile(1, Vector2i.ZERO, HoleTile.new(FLOOR))
	_view.refresh()
	await get_tree().process_frame

	assert_float(footprint.position.y).is_equal_approx(0.0625, 0.003)


func test_the_cursor_leaves_its_mark_on_the_highest_tile_under_it() -> void:
	for layer: int in range(1, 6):
		_hole.add_layer(layer)
	_hole.set_tile(2, Vector2i.ZERO, HoleTile.new(FLOOR))
	_view.open(_hole)
	_view.active_layer = 5

	_view.point_at(Vector2i.ZERO, null, HoleTile.new(FLOOR))

	var footprint: Node3D = _cursor_part(^"%Footprints").get_child(0)
	assert_float(footprint.position.y).is_equal_approx(2.0 * 0.0625, 0.003)


func test_the_height_of_the_cursor_hides_when_turned_off() -> void:
	_view.open(_hole)
	_view.point_at(Vector2i(1, 0), null, HoleTile.new(FLOOR))
	assert_bool(_cursor_part(^"%Height").visible).is_true()

	_view.hints.is_placement_height_shown = false

	assert_bool(_cursor_part(^"%Height").visible).is_false()


func test_the_numbers_under_the_cursor_hide() -> void:
	_hole.add_layer(1)
	_view.open(_hole)
	_view.active_layer = 1

	_view.point_at(Vector2i.ZERO, null, HoleTile.new(FLOOR))

	assert_bool((_view.get_node("%Numbers").get_child(0) as Node3D).visible).is_false()


func _cursor_part(path: NodePath) -> Node3D:
	return _view.get_node("%Cursor").get_node(path)
