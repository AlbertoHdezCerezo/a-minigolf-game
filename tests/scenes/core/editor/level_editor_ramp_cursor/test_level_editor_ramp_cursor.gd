extends GdUnitTestSuite
## LevelEditorRampCursor: it marks the tile a ramp can join with its free sides and the start
## of the ramp, and says why where there is none. EDIT-09.

const CURSOR: PackedScene = preload(
	"res://scenes/core/editor/level_editor_ramp_cursor/level_editor_ramp_cursor.tscn"
)
const LIBRARY: CourseTileLibrary = preload("res://resources/core/tile_libraries/course_tiles.tres")
const TILE: float = 0.25
const STEP: float = 0.0625

var _cursor: LevelEditorRampCursor
var _tool: LevelEditorRampTool
var _tab: LevelEditorTabData


## Two tiles side by side on layer 1: three sides of each are free.
func before_test() -> void:
	_cursor = auto_free(CURSOR.instantiate())
	_cursor.grid = LIBRARY.grid
	add_child(_cursor)
	var hole := HoleData.new()
	hole.add_layer(1)
	hole.set_tile(1, Vector2i.ZERO, HoleTile.new(&"floor"))
	hole.set_tile(1, Vector2i(1, 0), HoleTile.new(&"floor"))
	_tab = LevelEditorTabData.new(hole)
	_tab.active_layer = 1
	_tool = LevelEditorRampTool.new(LIBRARY)


func test_it_shows_nothing_before_the_pointer_has_been_over_the_level() -> void:
	_point_to(Vector2.INF)

	for part: NodePath in [^"%Tiles", ^"%Near", ^"%Stub", ^"%Label", ^"%Start"]:
		assert_bool(_part(part).visible).is_false()


func test_a_tile_a_ramp_can_join_is_marked_with_its_free_sides() -> void:
	_point_to(Vector2(1.3, 0.0))

	assert_vector(_part(^"%Tiles").position).is_equal_approx(
		Vector3(TILE, STEP, 0.0), Vector3.ONE * 0.003
	)
	assert_vector(_part(^"%Near").position).is_equal_approx(
		Vector3(1.5 * TILE, STEP, 0.0), Vector3.ONE * 0.003
	)
	assert_int(_visible_free_sides()).is_equal(2)
	assert_bool(_part(^"%Label").visible).is_false()


func test_the_start_of_the_ramp_goes_out_of_the_nearest_side() -> void:
	_point_to(Vector2(1.3, 0.0))

	var stub: Transform3D = _part(^"%Stub").transform
	var near: Vector3 = stub * Vector3(0.0, 0.0, -0.5)
	var far: Vector3 = stub * Vector3(0.0, 0.0, 0.5)
	assert_vector(near).is_equal_approx(Vector3(1.5 * TILE, STEP, 0.0), Vector3.ONE * 0.0001)
	assert_float(far.x).is_greater(near.x)
	assert_float(far.y).is_less(near.y)


func test_an_empty_place_says_there_is_no_tile() -> void:
	_point_to(Vector2(4.0, 2.0))

	assert_bool(_part(^"%Tiles").visible).is_true()
	assert_bool(_part(^"%Near").visible).is_false()
	assert_bool(_part(^"%Stub").visible).is_false()
	assert_str((_part(^"%Words") as Label3D).text).is_equal(tr("editor.ramp.no_tile"))


func test_what_cannot_be_picked_is_in_the_colour_of_danger() -> void:
	_point_to(Vector2(4.0, 2.0))
	assert_that(_color_of(^"%Tiles")).is_equal(_cursor.scheme.danger)

	_point_to(Vector2.ZERO)
	assert_that(_color_of(^"%Tiles")).is_equal(_cursor.scheme.ink)


func test_the_side_the_ramp_starts_from_stays_marked() -> void:
	_point_to(Vector2(1.3, 0.0))
	_tool.press(_tab, Vector2(1.3, 0.0), false)
	_tool.release()

	_cursor.show_tool(_tool)

	assert_bool(_part(^"%Start").visible).is_true()
	assert_vector(_part(^"%StartSide").position).is_equal_approx(
		Vector3(1.5 * TILE, STEP, 0.0), Vector3.ONE * 0.003
	)
	assert_str((_part(^"%Words") as Label3D).text).is_equal(tr("editor.ramp.same_layer"))


func test_its_outline_takes_in_its_words_and_is_empty_without_them() -> void:
	_point_to(Vector2(4.0, 2.0))
	var outline: PackedVector2Array = _cursor.outline_in(Basis.IDENTITY)
	var label: Vector3 = _part(^"%Label").position
	assert_bool(Geometry2D.is_point_in_polygon(Vector2(label.x, label.y), outline)).is_true()

	_point_to(Vector2.ZERO)
	assert_bool(_cursor.outline_in(Basis.IDENTITY).is_empty()).is_true()


func _point_to(place: Vector2) -> void:
	_tool.follow(_tab, place)
	_cursor.show_tool(_tool)


func _part(path: NodePath) -> Node3D:
	return _cursor.get_node(path)


func _visible_free_sides() -> int:
	return (
		_part(^"%Free")
		. get_children()
		. filter(func(line: Node3D) -> bool: return line.visible)
		. size()
	)


func _color_of(path: NodePath) -> Color:
	var mark: MeshInstance3D = _part(path)
	return (mark.material_override as ShaderMaterial).get_shader_parameter(&"color")
