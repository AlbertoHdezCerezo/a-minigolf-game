extends GdUnitTestSuite
## LevelEditorCursor: over an empty place it shows the tile to be placed at its height, with
## lines down to a mark on what is below; over a tile, a mark on that tile alone. EDIT-02,
## EDIT-04, EDIT-05.

const CURSOR: PackedScene = preload(
	"res://scenes/core/editor/level_editor_cursor/level_editor_cursor.tscn"
)
const LIBRARY: CourseTileLibrary = preload("res://resources/core/tile_libraries/course_tiles.tres")
const TILE: float = 0.25
const STEP: float = 0.0625
## As far as a mark is lifted off its floor, and a little more.
const NEAR: float = 0.003

var _cursor: LevelEditorCursor


func before_test() -> void:
	_cursor = auto_free(CURSOR.instantiate())
	_cursor.grid = LIBRARY.grid
	add_child(_cursor)


func test_it_shows_nothing_at_first() -> void:
	for part: NodePath in [^"%Taken", ^"%Outline", ^"%Height"]:
		assert_bool(_part(part).visible).is_false()


func test_the_tile_to_be_placed_stands_on_its_cell_and_layer() -> void:
	_cursor.show_new(_tile(&"floor", Vector2i(2, 1), 4), [null], true)

	var place := Vector3(2.0 * TILE, 4.0 * STEP, TILE)
	assert_vector(_model().position).is_equal_approx(place, Vector3.ONE * 0.0001)
	assert_vector(_part(^"%Outline").position).is_equal_approx(place, Vector3.ONE * NEAR)


func test_the_same_tile_is_baked_once() -> void:
	_cursor.show_new(_tile(&"floor", Vector2i.ZERO, 4), [null], true)
	var model: HoleBuild = _model()

	_cursor.show_new(_tile(&"floor", Vector2i(1, 0), 4), [null], true)
	assert_object(_model()).is_same(model)

	_cursor.show_new(_tile(&"floor", Vector2i(1, 0), 4, 1), [null], true)
	assert_bool(model.is_queued_for_deletion()).is_true()


func test_the_tile_to_be_placed_casts_no_shadow() -> void:
	_cursor.show_new(_tile(&"ramp_1", Vector2i.ZERO, 4), [null], true)

	for mesh: GeometryInstance3D in _model().find_children("*", "GeometryInstance3D", true, false):
		assert_int(mesh.cast_shadow).is_equal(GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func test_with_no_tile_to_place_only_its_place_shows() -> void:
	_cursor.show_new(_tile(&"floor", Vector2i.ZERO, 4), [null], true)

	_cursor.show_new(_tile(&"floor", Vector2i.ZERO, 4), [null], false)

	assert_bool(_model().visible).is_false()
	assert_bool(_part(^"%Outline").visible).is_true()


func test_over_nothing_its_mark_is_on_the_lowest_layer() -> void:
	_cursor.show_new(_tile(&"floor", Vector2i.ZERO, 4), [null], true)

	assert_float(_footprint(0).position.y).is_between(0.0, NEAR)
	# The slab is one step thick: the lines start under it.
	assert_float(_drop(0).position.y).is_equal_approx(3.0 * STEP, 0.0001)
	assert_float(_drop(0).scale.y).is_equal_approx(3.0 * STEP, 0.0001)


func test_over_a_ramp_its_mark_and_its_lines_follow_the_slope() -> void:
	var ramp: PlacedTile = _tile(&"ramp_2", Vector2i.ZERO, 0)

	_cursor.show_new(_tile(&"floor", Vector2i.ZERO, 4), [ramp], true)

	var mark: Transform3D = _footprint(0).transform
	assert_float((mark * Vector3(-0.5, 0.0, 0.0)).y).is_between(0.0, NEAR)
	assert_float((mark * Vector3(0.5, 0.0, 0.0)).y).is_between(2.0 * STEP, 2.0 * STEP + NEAR)
	assert_float(_drop(0).scale.y).is_equal_approx(3.0 * STEP, 0.0001)
	assert_float(_drop(1).scale.y).is_equal_approx(STEP, 0.0001)


func test_a_long_tile_marks_what_is_under_each_of_its_cells() -> void:
	var under: PlacedTile = _tile(&"floor", Vector2i(1, 0), 2)

	_cursor.show_new(_tile(&"ramp_long", Vector2i.ZERO, 4), [null, under], true)

	assert_float(_footprint(0).position.y).is_between(0.0, NEAR)
	assert_float(_footprint(1).position.y).is_between(2.0 * STEP, 2.0 * STEP + NEAR)


func test_a_mark_left_from_a_longer_tile_hides() -> void:
	_cursor.show_new(_tile(&"ramp_long", Vector2i.ZERO, 4), [null, null], true)

	_cursor.show_new(_tile(&"floor", Vector2i.ZERO, 4), [null], true)

	assert_bool(_footprint(0).visible).is_true()
	assert_bool(_footprint(1).visible).is_false()


func test_on_the_lowest_layer_there_is_no_way_down() -> void:
	_cursor.show_new(_tile(&"floor", Vector2i.ZERO, 0), [null], true)

	assert_bool(_part(^"%Drops").visible).is_false()
	assert_bool(_part(^"%Footprints").visible).is_false()
	assert_bool(_part(^"%Badge").is_visible_in_tree()).is_true()


func test_its_number_leaves_the_cup_clear() -> void:
	_cursor.show_new(_tile(&"cup", Vector2i.ZERO, 0), [null], true)

	assert_float(_part(^"%Badge").position.length()).is_greater(0.05)


func test_without_its_height_the_tile_still_shows() -> void:
	_cursor.is_height_shown = false

	_cursor.show_new(_tile(&"floor", Vector2i.ZERO, 4), [null], true)

	assert_bool(_part(^"%Height").visible).is_false()
	assert_bool(_model().visible).is_true()


func test_over_a_tile_only_that_tile_is_marked() -> void:
	_cursor.show_new(_tile(&"floor", Vector2i.ZERO, 4), [null], true)

	_cursor.show_over(_tile(&"ramp_long", Vector2i.ZERO, 4))

	assert_vector(_part(^"%Taken").position).is_equal_approx(
		Vector3(0.5 * TILE, 4.5 * STEP, 0.0), Vector3.ONE * NEAR
	)
	assert_bool(_model().visible).is_false()
	assert_bool(_part(^"%Outline").visible).is_false()
	assert_bool(_part(^"%Height").visible).is_false()


func test_its_outline_goes_from_the_tile_down_to_its_mark() -> void:
	_cursor.show_new(_tile(&"floor", Vector2i.ZERO, 4), [null], true)

	# Seen from the side: as wide as a tile, and from the ground to the top of it.
	var box: Rect2 = _box(_cursor.outline_in(Basis.IDENTITY))
	assert_vector(box.size).is_equal_approx(Vector2(TILE, 4.0 * STEP), Vector2.ONE * 0.0001)

	_cursor.show_over(_tile(&"floor", Vector2i.ZERO, 4))
	assert_bool(_cursor.outline_in(Basis.IDENTITY).is_empty()).is_true()


func test_without_its_height_its_outline_is_the_tile_alone() -> void:
	_cursor.is_height_shown = false
	_cursor.show_new(_tile(&"floor", Vector2i.ZERO, 4), [null], true)

	var box: Rect2 = _box(_cursor.outline_in(Basis.IDENTITY))

	assert_vector(box.size).is_equal_approx(Vector2(TILE, STEP), Vector2.ONE * 0.0001)


func _tile(id: StringName, cell: Vector2i, layer: int, turns: int = 0) -> PlacedTile:
	return PlacedTile.new(LIBRARY.find(id), HoleTile.new(id, turns), cell, layer, LIBRARY.grid)


func _part(path: NodePath) -> Node3D:
	return _cursor.get_node(path)


## The model of the tile to be placed: the newest, as one it replaces goes a frame later.
func _model() -> HoleBuild:
	return _cursor.find_children("*", "HoleBuild", false, false).back()


func _footprint(index: int) -> Node3D:
	return _part(^"%Footprints").get_child(index)


func _drop(index: int) -> Node3D:
	return _part(^"%Drops").get_child(index)


func _box(outline: PackedVector2Array) -> Rect2:
	var box := Rect2(outline[0], Vector2.ZERO)
	for point: Vector2 in outline:
		box = box.expand(point)
	return box
