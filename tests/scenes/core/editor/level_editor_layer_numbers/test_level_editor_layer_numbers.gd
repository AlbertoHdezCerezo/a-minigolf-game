extends GdUnitTestSuite
## LevelEditorLayerNumbers: every tile has the number of its layer, in the middle or beside it
## where it shows whole, dark on the layer being edited. EDIT-05.

const NUMBERS: PackedScene = preload(
	"res://scenes/core/editor/level_editor_layer_numbers/level_editor_layer_numbers.tscn"
)
const LIBRARY: CourseTileLibrary = preload("res://resources/core/tile_libraries/course_tiles.tres")
const TILE: float = 0.25
const STEP: float = 0.0625
const WATER_DEPTH: float = 0.03
## The sides towards the camera.
const NEAR: int = GridSide.EAST | GridSide.SOUTH
const TOLERANCE: Vector3 = Vector3.ONE * 0.0001

var _numbers: LevelEditorLayerNumbers
var _camera: Camera3D
var _hole: HoleData


func before_test() -> void:
	_numbers = auto_free(NUMBERS.instantiate())
	add_child(_numbers)
	# As the editor looks at a level: from the south-east, down.
	_camera = auto_free(Camera3D.new())
	_camera.rotation_degrees = Vector3(-45.0, 45.0, 0.0)
	add_child(_camera)
	_hole = HoleData.new()
	for layer: int in range(1, 11):
		_hole.add_layer(layer)


func test_a_tile_has_the_number_of_its_layer_in_its_middle() -> void:
	_place(3, Vector2i(2, 1), &"floor")

	_show()

	assert_array(_texts()).is_equal(["3"])
	assert_vector(_shown()[0].position).is_equal_approx(
		Vector3(2.0 * TILE, 3.0 * STEP, TILE), TOLERANCE
	)


func test_the_number_of_a_long_ramp_is_half_way_up_it() -> void:
	_place(0, Vector2i.ZERO, &"ramp_long")

	_show()

	var tile: PlacedTile = PlacedTile.new(
		LIBRARY.find(&"ramp_long"), _hole.tile_at(0, Vector2i.ZERO), Vector2i.ZERO, 0, LIBRARY.grid
	)
	var middle := Vector2(0.5 * TILE, 0.0)
	assert_vector(_shown()[0].position).is_equal_approx(
		Vector3(middle.x, tile.floor_at(middle), middle.y), TOLERANCE
	)


func test_the_number_of_a_water_tile_is_on_the_water() -> void:
	_place(0, Vector2i.ZERO, &"water")

	_show()

	assert_vector(_shown()[0].position).is_equal_approx(Vector3.DOWN * WATER_DEPTH, TOLERANCE)


func test_the_number_of_the_cup_leaves_its_middle_clear() -> void:
	_place(0, Vector2i.ZERO, &"cup")

	_show()

	assert_float(_shown()[0].position.length()).is_greater(0.05)


func test_every_tile_has_room_for_its_number_however_it_is_turned_and_walled(
	layer: int, _test_parameters: Array = [[0], [10]]
) -> void:
	for tile: CourseTile in LIBRARY.tiles:
		var sets: Array[int] = [0]
		sets.append_array(tile.wall_variants.values())
		for walls: int in sets:
			for turns: int in GridSide.TURNS:
				var turned: int = GridSide.rotated(walls, turns)
				# Two digits are too wide to go past the post behind two walls.
				if layer >= 10 and tile.id == &"bumper_post" and turned & NEAR == NEAR:
					continue
				_hole.set_tile(layer, Vector2i.ZERO, HoleTile.new(tile.id, turns, turned))
				_show()
				(
					assert_int(_shown().size())
					. override_failure_message("%s %d turns, walls %d" % [tile.id, turns, turned])
					. is_equal(1)
				)


func test_a_number_too_wide_for_its_tile_is_left_out() -> void:
	_place(10, Vector2i.ZERO, &"narrow_hall")
	_show()
	assert_int(_shown().size()).is_equal(1)

	_shown()[0].two_digit_stretch = 2.0
	_show()

	assert_int(_shown().size()).is_equal(0)


func test_numbers_of_lower_layers_hide_where_the_cursor_covers_them() -> void:
	_place(0, Vector2i.ZERO, &"floor")
	_place(0, Vector2i(4, 0), &"floor")
	_place(3, Vector2i(0, 4), &"floor")
	_numbers.layer = 3
	_show()
	# A square far larger than a number, round the middle of the view.
	var around := PackedVector2Array(
		[Vector2(-0.1, -0.1), Vector2(0.1, -0.1), Vector2(0.1, 0.1), Vector2(-0.1, 0.1)]
	)

	_numbers.leave_clear(around)

	assert_int(_shown().size()).is_equal(2)
	_numbers.leave_clear(PackedVector2Array())
	assert_int(_shown().size()).is_equal(3)


func test_a_number_the_cursor_only_touches_hides_too() -> void:
	_place(0, Vector2i.ZERO, &"floor")
	_numbers.layer = 3
	_show()

	# Its near edge is 2 cm from the middle of the number, which is 5 cm wide.
	_numbers.leave_clear(
		PackedVector2Array(
			[Vector2(0.02, -1.0), Vector2(1.0, -1.0), Vector2(1.0, 1.0), Vector2(0.02, 1.0)]
		)
	)

	assert_int(_shown().size()).is_equal(0)


func test_a_number_half_hidden_by_a_block_in_front_moves_away_from_it() -> void:
	_place(0, Vector2i.ZERO, &"floor")
	_place(3, Vector2i(1, 0), &"floor")

	_show()

	assert_array(_texts()).is_equal(["0", "3"])
	assert_float(_shown()[0].position.x).is_less(-0.01)


func test_a_tile_hidden_by_a_block_in_front_has_no_number() -> void:
	_place(0, Vector2i.ZERO, &"floor")
	for cell: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		_place(8, cell, &"floor")

	_show()

	assert_array(_texts()).is_equal(["8", "8", "8"])


func test_the_numbers_of_the_layer_being_edited_are_dark() -> void:
	_place(0, Vector2i.ZERO, &"floor")
	_place(1, Vector2i(-2, 0), &"floor")
	_show()

	_numbers.layer = 1

	var scheme: UiColourSchemeConfig = _shown()[0].scheme
	assert_that(_number_of(_shown()[0]).modulate).is_equal(scheme.ink)
	assert_that(_number_of(_shown()[1]).modulate).is_equal(scheme.ink_inverse)


func test_a_smaller_level_shows_fewer_numbers() -> void:
	_place(0, Vector2i.ZERO, &"floor")
	_place(1, Vector2i(-2, 0), &"floor")
	_show()

	_hole.set_tile(0, Vector2i.ZERO, null)
	_show()

	assert_array(_texts()).is_equal(["1"])


func _place(layer: int, cell: Vector2i, tile: StringName) -> void:
	_hole.set_tile(layer, cell, HoleTile.new(tile))


func _show() -> void:
	var build: HoleBuild = auto_free(TileHoleBuilder.new(LIBRARY).bake(_hole))
	_numbers.show_build(build, _camera, LIBRARY.grid)


func _shown() -> Array[LevelEditorLayerBadge]:
	var badges: Array[LevelEditorLayerBadge] = []
	for badge: LevelEditorLayerBadge in _numbers.get_children():
		if badge.visible:
			badges.append(badge)
	return badges


func _texts() -> Array[String]:
	var texts: Array[String] = []
	for badge: LevelEditorLayerBadge in _shown():
		texts.append(_number_of(badge).text)
	return texts


func _number_of(badge: LevelEditorLayerBadge) -> Label3D:
	return badge.get_node("%Number")
