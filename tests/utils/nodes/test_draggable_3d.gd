extends GdUnitTestSuite
## Draggable3D: grabbed within a circle around its anchor as the camera shows it, never
## smaller than a fingertip, and nowhere else. SHOT-01, ARC-11.

const SCREEN: Vector2i = Vector2i(402, 874)
## Metres of world the camera shows from the top of the screen to the bottom.
const VIEW_HEIGHT: float = 10.0

var _draggable: Draggable3D
var _config: InputConfig
var _centre: Vector2


func before_test() -> void:
	_config = InputConfig.new()
	var screen: SubViewport = auto_free(SubViewport.new())
	screen.size = SCREEN
	add_child(screen)
	var camera: Camera3D = auto_free(Camera3D.new())
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = VIEW_HEIGHT
	camera.position.z = 5.0
	screen.add_child(camera)
	var anchor: Node3D = auto_free(Node3D.new())
	screen.add_child(anchor)
	_draggable = auto_free(Draggable3D.new())
	_draggable.anchor = anchor
	_draggable.input_config = _config
	screen.add_child(_draggable)
	_centre = Vector2(SCREEN) / 2.0


func test_a_press_on_the_anchor_is_taken() -> void:
	_draggable.radius = 0.5

	assert_bool(_draggable.accepts(_press_at(_centre))).is_true()


func test_a_press_inside_the_anchor_but_past_a_fingertip_is_taken() -> void:
	_draggable.radius = 0.5

	var inside: float = 0.9 * _pixels(0.5)

	assert_float(inside).is_greater(_fingertip_radius())
	assert_bool(_draggable.accepts(_press_at(_centre + Vector2(inside, 0.0)))).is_true()


func test_a_small_anchor_is_still_a_fingertip_wide() -> void:
	_draggable.radius = 0.01

	var near: float = 0.9 * _fingertip_radius()

	assert_bool(_draggable.accepts(_press_at(_centre + Vector2(0.0, near)))).is_true()


func test_a_press_past_the_anchor_and_a_fingertip_is_not_taken() -> void:
	_draggable.radius = 0.5

	var outside: float = 1.1 * maxf(_pixels(0.5), _fingertip_radius())

	assert_bool(_draggable.accepts(_press_at(_centre - Vector2(outside, 0.0)))).is_false()


func _press_at(at: Vector2) -> DragData:
	var drag := DragData.new()
	drag.start_position = at
	return drag


func _pixels(metres: float) -> float:
	return metres / VIEW_HEIGHT * SCREEN.y


func _fingertip_radius() -> float:
	return _config.min_touch_size * SCREEN.x / 2.0
