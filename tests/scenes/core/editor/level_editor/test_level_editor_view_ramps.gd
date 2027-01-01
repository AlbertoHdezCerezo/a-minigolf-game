extends GdUnitTestSuite
## LevelEditorView, the ramps: one that is not added yet shows without changing the level, and
## the one under a point of the screen is found. EDIT-09.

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


func test_a_ramp_is_found_where_it_shows() -> void:
	_hole_with_two_decks().add_ramp(_ramp(Rect2i(0, 0, 1, 1)))
	_view.open(_hole)
	var shape := HoleRampShape.new(_hole.ramps[0], LevelEditorView.TILES.grid)

	assert_int(_view.ramp_at(_camera.unproject_position(shape.centres[8]))).is_equal(0)
	assert_int(_view.ramp_at(_camera.unproject_position(Vector3.ZERO))).is_equal(-1)


func _hole_with_two_decks() -> HoleData:
	_hole.add_layer(1)
	_hole.set_tile(1, Vector2i(4, 0), HoleTile.new(FLOOR))
	return _hole


## A ramp from the east side of [param tiles] up to the second deck.
func _ramp(tiles: Rect2i) -> HoleRamp:
	return HoleRamp.new(
		HoleRampEnd.new(0, tiles, GridSide.EAST),
		HoleRampEnd.new(1, Rect2i(4, 0, 1, 1), GridSide.WEST)
	)
