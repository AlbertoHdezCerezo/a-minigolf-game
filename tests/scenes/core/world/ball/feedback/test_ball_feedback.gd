extends GdUnitTestSuite
## BallFeedback: a real ball shot on a small floor with a wall, checked by what the players of
## its sound channels are made to play and by what its ready pulse tells the ball's shader.
## BALL-06, BALL-09, ARC-09, ARC-18.

const Fixture := preload("res://tests/scenes/core/world/ball/test_ball_fixture.gd")
const BALL_SCENE: PackedScene = preload("res://scenes/core/world/ball/ball.tscn")
## How much faster than real time the shots run, as in the ball's own spec.
const TIME_SCALE: int = 20
const STEPS_PER_SECOND: int = 60
const MAX_STEPS: int = 1200
## The frames a second in which the roll's sound moves, and enough of them for it to die away.
const FRAMES_PER_SECOND: int = 60
const FADED_FRAMES: int = 60
## A shot that comes to rest on the floor: a harder one rolls off its edge.
const SHORT_SHOT: float = 1.0
## The players of the ball's sounds, from the ball.
const ROLL: NodePath = ^"Feedback/Roll/Sound/Player"
const KNOCK: NodePath = ^"Feedback/WallHit/Sound/Player"
const THUD: NodePath = ^"Feedback/Landing/Sound/Player"
const SWING: NodePath = ^"Feedback/Shot/Sound/Player"

var _hole: Fixture
var _ball: Ball


func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	Engine.physics_ticks_per_second = STEPS_PER_SECOND * TIME_SCALE
	_hole = auto_free(Fixture.new())
	add_child(_hole)
	_hole.add_floor(Vector3.ZERO, Vector2(8.0, 2.0))
	_hole.add_wall(Vector3(1.0, 0.1, 0.0), Vector3(0.1, 0.2, 2.0))
	_ball = BALL_SCENE.instantiate()
	_ball.config = BallConfig.new()
	_hole.add_child(_ball)
	_ball.place_at(Vector3(-1.0, _ball.config.radius, 0.0))
	# The roll's sound moves only in _hear(): just after the physics clock changes, Godot can
	# give a frame a delta under 0, and a fade would run backwards.
	_player(ROLL).set_process(false)


func after_test() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = STEPS_PER_SECOND


func test_a_ball_that_becomes_ready_pops_by_its_radius() -> void:
	var feedback: BallFeedback = _ball.get_node(^"Feedback")
	var pulse: BallReadyPulseFeedbackChannel = _ball.get_node(^"Feedback/Ready/ReadyPulse")

	feedback.become_ready()
	pulse._process(0.05)

	assert_bool(pulse.is_playing()).is_true()
	assert_float(_pop(&"pop_size")).is_greater(1.0)
	assert_float(_pop(&"pop_lift")).is_equal_approx(
		(_pop(&"pop_size") - 1.0) * _ball.config.radius, 0.000001
	)


func test_a_ball_that_stops_being_ready_is_its_own_size_at_once() -> void:
	var feedback: BallFeedback = _ball.get_node(^"Feedback")
	var pulse: BallReadyPulseFeedbackChannel = _ball.get_node(^"Feedback/Ready/ReadyPulse")
	feedback.become_ready()
	pulse._process(0.05)

	feedback.stop_being_ready()

	assert_bool(pulse.is_playing()).is_false()
	assert_float(_pop(&"pop_size")).is_equal(1.0)
	assert_float(_pop(&"pop_lift")).is_equal(0.0)


func test_the_roll_is_heard_while_the_ball_rolls_and_gone_once_it_rests() -> void:
	_ball.shoot(Vector3.LEFT * SHORT_SHOT)

	await _step(20)
	_hear(1)
	var rolling: float = _player(ROLL).get_volume()
	await _step_until(func() -> bool: return _ball.is_at_rest)
	_hear(FADED_FRAMES)

	assert_bool(_ball.is_at_rest).is_true()
	assert_float(rolling).is_greater(0.0)
	assert_float(_player(ROLL).get_volume()).is_equal(0.0)
	assert_int(_player(ROLL).state).is_equal(ContactSoundPlayer.State.SILENT)


func test_a_reset_mid_roll_ends_the_roll_without_waiting_as_over_a_hop() -> void:
	_ball.shoot(Vector3.LEFT * 2.0)
	await _step(20)
	_hear(1)

	_ball.place_at(Vector3(-1.0, _ball.config.radius, 0.0))
	await _step(2)

	assert_int(_player(ROLL).state).is_equal(ContactSoundPlayer.State.FOLLOWING)


func test_the_roll_is_the_sound_of_the_ground_the_ball_rolls_on() -> void:
	var sand_roll: ContactSound = ContactSound.new()
	sand_roll.track = AudioStreamWAV.new()
	sand_roll.is_continuous = true
	var sand: SoundMaterial = SoundMaterial.new()
	_ball_material().contacts[sand] = _sounds_with_roll(sand_roll)
	var ground: ContactSoundSource = ContactSoundSource.new()
	ground.material = sand
	_floor().add_child(ground)

	_ball.shoot(Vector3.LEFT * 2.0)
	await _step(20)

	assert_object(_player(ROLL).sound).is_same(sand_roll)
	_ball_material().contacts.erase(sand)


func test_a_shot_swings_harder_the_faster_it_is() -> void:
	var swing: MaterialContactSoundTones = _swing_tones()

	_ball.shoot(Vector3.LEFT * swing.full_contact_speed * 0.1)
	var soft: ContactSound = _player(SWING).sound
	await _step_until(func() -> bool: return _ball.is_at_rest)
	_ball.shoot(Vector3.LEFT * swing.full_contact_speed)

	assert_int(_player(SWING).state).is_equal(ContactSoundPlayer.State.BURST)
	assert_object(soft).is_same(swing.sounds[0])
	assert_object(_player(SWING).sound).is_same(swing.sounds[-1])


func test_a_wall_hit_knocks_while_the_roll_goes_on() -> void:
	var hits: Array[Collision3D] = []
	_ball.wall_hit.connect(func(hit: Collision3D) -> void: hits.append(hit))

	_ball.shoot(Vector3.RIGHT * 2.0)
	assert_int(_player(KNOCK).state).is_equal(ContactSoundPlayer.State.SILENT)
	await _step_until(func() -> bool: return not hits.is_empty())
	_hear(FADED_FRAMES)

	assert_int(_player(KNOCK).state).is_equal(ContactSoundPlayer.State.BURST)
	assert_int(_player(ROLL).state).is_not_equal(ContactSoundPlayer.State.SILENT)


func test_a_landing_with_no_thud_set_is_silent() -> void:
	var landing: Collision3D = Collision3D.new()
	landing.speed = 2.0
	landing.collider = _floor()

	(_ball.get_node(^"Feedback") as BallFeedback).land(landing)

	assert_int(_player(THUD).state).is_equal(ContactSoundPlayer.State.SILENT)


func _player(path: NodePath) -> ContactSoundPlayer:
	return _ball.get_node(path)


func _swing_tones() -> MaterialContactSoundTones:
	return (_ball.get_node(^"Feedback/Shot/Sound") as BurstSoundFeedbackChannel).tones


func _ball_material() -> SoundMaterial:
	return ContactSoundSource.of(_ball).material


## The floor's body: the first thing the fixture built.
func _floor() -> StaticBody3D:
	return _hole.get_child(0)


func _sounds_with_roll(roll: ContactSound) -> MaterialContactSounds:
	var sounds: MaterialContactSounds = MaterialContactSounds.new()
	sounds.roll = MaterialContactSoundTones.new()
	sounds.roll.sounds = [roll]
	return sounds


func _step(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _step_until(is_done: Callable) -> void:
	for step: int in MAX_STEPS:
		if is_done.call():
			return
		await get_tree().physics_frame


## Lets the roll's sound catch up with the ball: it moves between frames, not physics steps.
func _hear(frames: int) -> void:
	for frame: int in frames:
		_player(ROLL)._process(1.0 / FRAMES_PER_SECOND)


## What the ball's shader is told of the pop: `pop_size` or `pop_lift`.
func _pop(parameter: StringName) -> float:
	var mesh: MeshInstance3D = _ball.get_node(^"Mesh")
	return mesh.get_instance_shader_parameter(parameter)
