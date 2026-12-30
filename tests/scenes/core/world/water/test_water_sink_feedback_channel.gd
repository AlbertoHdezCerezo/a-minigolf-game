extends GdUnitTestSuite
## WaterSinkFeedbackChannel: it shows what fell in under the water where it went under,
## moves it on the way it was going, slowed by the water, and hides it when it is too deep
## to be seen.

const SUNK: ShaderMaterial = preload("res://scenes/core/world/water/water_sunk.tres")
const BALL_SCENE: PackedScene = preload("res://scenes/core/world/ball/ball.tscn")
const HEIGHT: float = -0.03
const TOLERANCE: float = 0.0005
const STEP: float = 1.0 / 60.0

var _water: Node3D
var _sunk: MeshInstance3D
var _sinking: WaterSinkFeedbackChannel
var _ball: Ball


func before_test() -> void:
	_water = auto_free(Node3D.new())
	add_child(_water)
	_sunk = MeshInstance3D.new()
	_sunk.material_override = SUNK
	_sunk.visible = false
	_water.add_child(_sunk)
	_sinking = WaterSinkFeedbackChannel.new()
	_sinking.sunk = _sunk
	_sinking.water_height = HEIGHT
	_water.add_child(_sinking)
	_ball = BALL_SCENE.instantiate()
	_ball.config = BallConfig.new()
	_ball.config.radius = 0.03
	add_child(_ball)
	auto_free(_ball)


func test_what_fell_in_shows_where_it_went_under() -> void:
	_sinking.play(_fall(Vector3(0.1, HEIGHT, 0.2), Vector3.DOWN))

	assert_bool(_sunk.visible).is_true()
	assert_vector(_place()).is_equal_approx(Vector3(0.1, HEIGHT, 0.2), Vector3.ONE * TOLERANCE)


func test_a_ball_that_fell_in_shows_as_big_as_it_is() -> void:
	_sinking.play(_fall(Vector3.ZERO, Vector3.DOWN))

	var size: float = _sunk.get_instance_shader_parameter(&"size")
	assert_float(size).is_equal_approx(0.03, TOLERANCE)


func test_it_dives_on_the_way_it_was_moving() -> void:
	_sinking.play(_fall(Vector3(0.0, HEIGHT, 0.0), Vector3(1.0, -1.0, 0.0)))

	_sinking._process(STEP)

	assert_float(_place().x).is_greater(0.0)
	assert_float(_place().y).is_less(HEIGHT)
	assert_float(_place().z).is_equal_approx(0.0, TOLERANCE)


func test_it_slides_further_than_it_dives() -> void:
	_sinking.sink_speed = 0.0
	_sinking.play(_fall(Vector3(0.0, HEIGHT, 0.0), Vector3(1.0, -1.0, 0.0)))

	for step: int in 10:
		_sinking._process(STEP)

	assert_float(_place().x).is_greater(HEIGHT - _place().y)


func test_it_is_gone_when_it_is_too_deep_to_be_seen() -> void:
	_sinking.play(_fall(Vector3(0.0, HEIGHT - 10.0, 0.0), Vector3.DOWN))

	_sinking._process(STEP)

	assert_bool(_sunk.visible).is_false()


func test_what_is_stopped_is_out_of_sight_at_once() -> void:
	_sinking.play(_fall(Vector3(0.0, HEIGHT, 0.0), Vector3.DOWN))

	_sinking.stop()

	assert_bool(_sunk.visible).is_false()


func _fall(point: Vector3, velocity: Vector3) -> FeedbackCue:
	var feedback_cue := FeedbackCue.new()
	feedback_cue.subject = _water
	feedback_cue.other = _ball
	feedback_cue.point = point
	feedback_cue.direction = velocity.normalized()
	feedback_cue.speed = velocity.length()
	return feedback_cue


func _place() -> Vector3:
	var place: Vector3 = _sunk.get_instance_shader_parameter(&"moved")
	return place
