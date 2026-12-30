extends GdUnitTestSuite
## BallReadyPulseFeedbackChannel: the pulse played by hand on its scene with a fresh config
## and a mesh to pop, its time moved on by hand, checked by whether it plays and shows and by
## the size it tells the ball's shader. How big the pop and the echo are is
## BallReadyPulseConfig's, with its own spec. BALL-09, ART-03, ARC-09, ARC-18, DBG-01.

const PULSE_SCENE: PackedScene = preload(
	"res://scenes/core/world/ball/ready_pulse/ball_ready_pulse_feedback_channel.tscn"
)
const TOLERANCE: float = 0.0001
const DURATION: float = 0.8
const BALL_RADIUS: float = 0.02

var _pulse: BallReadyPulseFeedbackChannel
var _mesh: MeshInstance3D
var _config: BallReadyPulseConfig


func before_test() -> void:
	_config = BallReadyPulseConfig.new()
	_config.duration = DURATION
	_mesh = auto_free(MeshInstance3D.new())
	add_child(_mesh)
	_pulse = auto_free(PULSE_SCENE.instantiate())
	_pulse.config = _config
	_pulse.ball_mesh = _mesh
	_pulse.ball_radius = BALL_RADIUS
	add_child(_pulse)


func test_it_shows_nothing_and_does_not_run_until_it_is_played() -> void:
	assert_bool(_pulse.is_playing()).is_false()
	assert_bool(_pulse.visible).is_false()
	assert_bool(_pulse.is_processing()).is_false()


func test_playing_it_shows_the_cue() -> void:
	_pulse.play(FeedbackCue.new())

	assert_bool(_pulse.is_playing()).is_true()
	assert_bool(_pulse.visible).is_true()
	assert_bool(_pulse.is_processing()).is_true()


func test_the_ball_swells_while_it_plays() -> void:
	_pulse.play(FeedbackCue.new())

	_pulse._process(DURATION * 0.1)

	assert_float(_pop_size()).is_greater(1.1)


func test_the_ball_grows_from_the_ground_up() -> void:
	_pulse.play(FeedbackCue.new())

	_pulse._process(DURATION * 0.1)

	assert_float(_pop_lift()).is_equal_approx((_pop_size() - 1.0) * BALL_RADIUS, TOLERANCE)


func test_it_ends_by_itself_with_the_ball_as_it_was() -> void:
	_pulse.play(FeedbackCue.new())

	_pulse._process(DURATION)

	assert_bool(_pulse.is_playing()).is_false()
	assert_bool(_pulse.visible).is_false()
	assert_bool(_pulse.is_processing()).is_false()
	assert_float(_pop_size()).is_equal_approx(1.0, TOLERANCE)
	assert_float(_pop_lift()).is_equal_approx(0.0, TOLERANCE)


func test_stopping_it_mid_cue_puts_the_ball_back_at_once() -> void:
	_pulse.play(FeedbackCue.new())
	_pulse._process(DURATION * 0.1)

	_pulse.stop()

	assert_bool(_pulse.is_playing()).is_false()
	assert_bool(_pulse.visible).is_false()
	assert_float(_pop_size()).is_equal_approx(1.0, TOLERANCE)
	assert_float(_pop_lift()).is_equal_approx(0.0, TOLERANCE)


func test_playing_it_again_starts_it_over() -> void:
	_pulse.play(FeedbackCue.new())
	_pulse._process(DURATION * 0.9)

	_pulse.play(FeedbackCue.new())
	_pulse._process(DURATION * 0.5)

	assert_bool(_pulse.is_playing()).is_true()


func test_a_change_of_its_config_shows_while_it_plays() -> void:
	_pulse.play(FeedbackCue.new())
	_pulse._process(DURATION * 0.1)
	var before: float = _pop_size()

	_config.set_value(&"pop_size", _config.pop_size * 2.0)
	_pulse._process(0.0)

	assert_float(_pop_size() - 1.0).is_equal_approx((before - 1.0) * 2.0, 0.001)


func test_a_longer_cue_set_while_it_plays_keeps_it_playing() -> void:
	_pulse.play(FeedbackCue.new())
	_pulse._process(DURATION * 0.9)

	_config.set_value(&"duration", DURATION * 2.0)
	_pulse._process(DURATION * 0.5)

	assert_bool(_pulse.is_playing()).is_true()


func test_the_echo_is_clear_from_the_balls_edge_as_much_as_its_config_says() -> void:
	_config.echo_gradient = 0.6

	_pulse.play(FeedbackCue.new())

	var clear_radius: float = _echo().get_instance_shader_parameter(&"clear_radius")
	var gradient: float = _echo().get_instance_shader_parameter(&"gradient")
	assert_float(clear_radius).is_equal_approx(BALL_RADIUS, TOLERANCE)
	assert_float(gradient).is_equal_approx(0.6, TOLERANCE)


func test_the_balls_mesh_is_never_moved() -> void:
	_pulse.play(FeedbackCue.new())

	_pulse._process(DURATION * 0.1)

	assert_vector(_mesh.scale).is_equal(Vector3.ONE)
	assert_vector(_mesh.position).is_equal(Vector3.ZERO)


## The ball's size as its shader reads it, as a share of its own.
func _pop_size() -> float:
	return _mesh.get_instance_shader_parameter(&"pop_size")


## How far the ball is lifted, as its shader reads it.
func _pop_lift() -> float:
	return _mesh.get_instance_shader_parameter(&"pop_lift")


func _echo() -> MeshInstance3D:
	return _pulse.get_node(^"Echo")
