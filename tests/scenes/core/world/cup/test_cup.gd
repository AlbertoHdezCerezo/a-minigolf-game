extends GdUnitTestSuite
## Cup: says whether a point is inside it, from its own radius and depth, wherever it stands;
## its sensor says when a ball falls in and when it leaves; and its liner, made of the cup's
## material, is what a ball in the pocket lies on. BALL-05, BALL-06, ARC-05, ARC-09.

const CUP_SCENE: PackedScene = preload("res://scenes/core/world/cup/cup.tscn")
const BALL_SCENE: PackedScene = preload("res://scenes/core/world/ball/ball.tscn")
const CUP_MATERIAL: SoundMaterial = preload("res://resources/core/sound/materials/cup.tres")
const PLACE: Vector3 = Vector3(2.0, 1.0, -3.0)
## Physics frames for the sensor to see a ball that was put somewhere.
const SENSOR_FRAMES: int = 3
## Long enough for a ball dropped into the cup to come to rest.
const MAX_STEPS: int = 600
const TOLERANCE: float = 0.002

var _cup: Cup
var _ball: Ball
var _entered: Array[Ball] = []
var _left: Array[Ball] = []


func before_test() -> void:
	_cup = CUP_SCENE.instantiate()
	add_child(_cup)
	auto_free(_cup)
	_cup.global_position = PLACE
	_ball = BALL_SCENE.instantiate()
	add_child(_ball)
	auto_free(_ball)
	_ball.place_at(PLACE + Vector3.UP)
	_entered = []
	_left = []
	_cup.ball_entered.connect(func(ball: Ball) -> void: _entered.append(ball))
	_cup.ball_left.connect(func(ball: Ball) -> void: _left.append(ball))
	await _wait_for_the_sensor()


func test_a_point_inside_the_rim_and_below_the_green_is_held() -> void:
	var point: Vector3 = PLACE + Vector3(_cup.radius * 0.5, -_cup.depth * 0.5, 0.0)

	assert_bool(_cup.holds(point)).is_true()


func test_a_point_past_the_rim_is_not_held() -> void:
	var point: Vector3 = PLACE + Vector3(_cup.radius * 1.01, -_cup.depth * 0.5, 0.0)

	assert_bool(_cup.holds(point)).is_false()


func test_a_point_above_the_green_is_not_held() -> void:
	assert_bool(_cup.holds(PLACE + Vector3.UP * 0.001)).is_false()


func test_a_point_below_the_bottom_is_not_held() -> void:
	assert_bool(_cup.holds(PLACE + Vector3.DOWN * _cup.depth * 1.01)).is_false()


func test_a_ball_on_the_bottom_of_the_cup_has_entered_it() -> void:
	_ball.place_at(_on_the_bottom())
	await _wait_for_the_sensor()

	assert_array(_entered).is_equal([_ball])
	assert_array(_left).is_empty()


func test_a_ball_on_the_green_over_the_cup_has_not_entered_it() -> void:
	_ball.place_at(PLACE + Vector3.UP * _ball.config.radius)
	await _wait_for_the_sensor()

	assert_array(_entered).is_empty()


func test_a_ball_that_dips_over_the_rim_has_not_entered_it() -> void:
	_ball.place_at(PLACE + Vector3.UP * (_ball.config.radius - 0.01))
	await _wait_for_the_sensor()

	assert_array(_entered).is_empty()


func test_a_ball_taken_out_of_the_cup_has_left_it() -> void:
	_ball.place_at(_on_the_bottom())
	await _wait_for_the_sensor()

	_ball.place_at(PLACE + Vector3.UP)
	await _wait_for_the_sensor()

	assert_array(_left).is_equal([_ball])


func test_the_liner_is_made_of_the_cups_material() -> void:
	var source: ContactSoundSource = ContactSoundSource.of(_cup.get_node("%Liner"))

	assert_object(source.material).is_same(CUP_MATERIAL)


func test_the_ball_has_sounds_of_its_own_against_the_cup() -> void:
	var ball_source: ContactSoundSource = ContactSoundSource.of(_ball)
	var on_cup: MaterialContactSounds = ball_source.material.sounds_against(CUP_MATERIAL)

	assert_object(on_cup).is_not_same(ball_source.material.default_contacts)
	assert_object(on_cup.thud).is_not_null()
	assert_object(on_cup.knock).is_not_null()
	assert_object(on_cup.roll).is_not_null()


func test_a_ball_dropped_into_the_cup_comes_to_rest_on_the_liner() -> void:
	var grounds: Array[Object] = []
	_ball.landed.connect(func(collision: Collision3D) -> void: grounds.append(collision.collider))
	_ball.place_at(PLACE + Vector3.UP * _ball.config.radius)

	_ball.shoot(Vector3.DOWN * 0.1)
	await _step_until_rest()

	assert_vector(_ball.global_position).is_equal_approx(_on_the_bottom(), Vector3.ONE * TOLERANCE)
	assert_array(grounds).is_not_empty()
	assert_object(grounds[0]).is_same(_cup.get_node("%Liner"))


## Where the centre of the ball is when it lies on the bottom of the cup.
func _on_the_bottom() -> Vector3:
	return PLACE + Vector3.DOWN * (_cup.depth - Cup.LINER_INSET - _ball.config.radius)


func _step_until_rest() -> void:
	for step: int in MAX_STEPS:
		await get_tree().physics_frame
		if _ball.is_at_rest:
			return
	fail("The ball did not come to rest within %d steps." % MAX_STEPS)


func _wait_for_the_sensor() -> void:
	for frame: int in SENSOR_FRAMES:
		await get_tree().physics_frame
