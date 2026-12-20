extends GdUnitTestSuite
## BallAudio: the roll followed and wall hits knocked by hand on a node with a fresh config,
## checked by what is to play, how loud and how high; then on a real ball rolling on a small
## floor, checked by what the ball makes it play. BALL-06, ARC-09, DBG-01.

const Fixture := preload("res://tests/scenes/core/ball/test_ball_fixture.gd")
const BALL_SCENE: PackedScene = preload("res://scenes/core/ball/ball.tscn")
## How much faster than real time the real ball's shots run, as in the ball's own spec.
const TIME_SCALE: int = 20
const STEPS_PER_SECOND: int = 60
const MAX_STEPS: int = 1200

const MIN_SPEED: float = 0.1
const FULL_SPEED: float = 2.0
## Long enough for the roll to fade all the way in or out.
const FADE: float = 5.0

var _audio: BallAudio
var _config: BallAudioConfig
var _default_loop: AudioStreamWAV = AudioStreamWAV.new()
var _default_knock: AudioStreamWAV = AudioStreamWAV.new()


func before_test() -> void:
	_config = BallAudioConfig.new()
	_config.roll_min_speed = MIN_SPEED
	_config.roll_full_speed = FULL_SPEED
	_config.default_sounds = _sounds_with(_default_loop, _default_knock)
	_audio = auto_free(BallAudio.new())
	_audio.config = _config
	add_child(_audio)


func after_test() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = STEPS_PER_SECOND


func test_the_roll_is_silent_before_rolling_in_the_air_and_below_the_slowest_speed() -> void:
	_audio._process(FADE)
	assert_float(_audio.get_roll_volume()).is_equal(0.0)

	assert_float(_roll_volume_at(FULL_SPEED, false)).is_equal(0.0)
	assert_float(_roll_volume_at(MIN_SPEED * 0.5, true)).is_equal(0.0)


func test_the_roll_is_louder_and_higher_the_faster_the_ball_rolls() -> void:
	var slow: float = _roll_volume_at(MIN_SPEED, true)
	var slow_pitch: float = _roll_player().pitch_scale
	var fast: float = _roll_volume_at(FULL_SPEED * 2.0, true)
	var fast_pitch: float = _roll_player().pitch_scale

	assert_float(slow).is_equal_approx(db_to_linear(_config.roll_volume_min_db), 0.0001)
	assert_float(fast).is_equal_approx(db_to_linear(_config.roll_volume_max_db), 0.0001)
	assert_float(slow_pitch).is_equal_approx(_config.roll_pitch_min, 0.0001)
	assert_float(fast_pitch).is_equal_approx(_config.roll_pitch_max, 0.0001)


func test_the_roll_fades_instead_of_jumping() -> void:
	_audio.follow(FULL_SPEED, true, &"")

	_audio._process(_config.roll_fade_time * 0.1)

	assert_float(_audio.get_roll_volume()).is_between(0.001, 0.5)


func test_the_roll_keeps_playing_through_a_short_hop_and_fades_in_a_longer_flight() -> void:
	var rolling: float = _roll_volume_at(FULL_SPEED, true)

	_audio.follow(FULL_SPEED, false, &"")
	_audio._process(_config.roll_air_hold_time * 0.5)
	assert_float(_audio.get_roll_volume()).is_equal_approx(rolling, 0.0001)

	_audio._process(_config.roll_air_hold_time)
	_audio._process(FADE)
	assert_float(_audio.get_roll_volume()).is_equal(0.0)


func test_the_roll_dies_away_when_the_ball_stops_instead_of_cutting() -> void:
	var rolling: float = _roll_volume_at(FULL_SPEED, true)

	_audio.follow(0.0, true, &"")
	_audio._process(_config.roll_fade_out_time)

	assert_float(_audio.get_roll_volume()).is_between(rolling * 0.2, rolling * 0.5)


func test_the_roll_plays_the_loop_of_the_surface_under_the_ball() -> void:
	var sand_loop: AudioStreamWAV = AudioStreamWAV.new()
	_config.sounds_by_surface[&"sand"] = _sounds_with(sand_loop, null)

	_audio.follow(FULL_SPEED, true, &"sand")
	assert_object(_roll_player().stream).is_same(sand_loop)
	_audio.follow(FULL_SPEED, true, &"a surface with no sounds of its own")
	assert_object(_roll_player().stream).is_same(_default_loop)


func test_a_ball_with_no_sounds_set_rolls_silently() -> void:
	_config.default_sounds = null

	assert_float(_roll_volume_at(FULL_SPEED, true)).is_equal(0.0)


func test_a_harder_wall_hit_knocks_louder_up_to_the_loudest() -> void:
	_audio.play_knock(_hit(0.0, &""))
	var softest: float = _knock_player().volume_db
	_audio.play_knock(_hit(_config.full_impact_speed * 0.5, &""))
	var middle: float = _knock_player().volume_db
	_audio.play_knock(_hit(_config.full_impact_speed * 3.0, &""))
	var hardest: float = _knock_player().volume_db

	assert_float(softest).is_equal_approx(_config.knock_volume_min_db, 0.0001)
	assert_float(middle).is_between(softest + 0.1, hardest - 0.1)
	assert_float(hardest).is_equal_approx(_config.knock_volume_max_db, 0.0001)


func test_a_knock_is_the_sound_of_the_wall_hit() -> void:
	var metal_knock: AudioStreamWAV = AudioStreamWAV.new()
	_config.sounds_by_surface[&"metal"] = _sounds_with(null, metal_knock)

	_audio.play_knock(_hit(1.0, &"metal"))
	assert_object(_knock_player().stream).is_same(metal_knock)
	_audio.play_knock(_hit(1.0, &""))
	assert_object(_knock_player().stream).is_same(_default_knock)


func test_each_knock_is_pitched_a_little_differently_within_the_variation() -> void:
	_audio.set_seed(7)
	_audio.play_knock(_hit(1.0, &""))
	var first: float = _knock_player().pitch_scale
	_audio.play_knock(_hit(1.0, &""))
	var second: float = _knock_player().pitch_scale

	assert_float(first).is_not_equal(second)
	for pitch: float in [first, second]:
		assert_float(absf(pitch - 1.0)).is_less_equal(_config.pitch_variation)


func test_a_wall_with_no_knock_set_is_hit_silently() -> void:
	_config.default_sounds = null

	_audio.play_knock(_hit(1.0, &""))

	assert_object(_knock_player().stream).is_null()


func test_a_landing_thuds_with_the_sound_of_the_ground_louder_the_harder_it_lands() -> void:
	var thud: AudioStreamWAV = AudioStreamWAV.new()
	_config.default_sounds.thuds.append(thud)

	_audio.play_thud(_hit(0.0, &""))
	var softest: float = _thud_player().volume_db
	_audio.play_thud(_hit(_config.full_impact_speed * 2.0, &""))

	assert_object(_thud_player().stream).is_same(thud)
	assert_float(softest).is_equal_approx(_config.thud_volume_min_db, 0.0001)
	assert_float(_thud_player().volume_db).is_equal_approx(_config.thud_volume_max_db, 0.0001)


func test_a_harder_shot_plays_a_harder_swing_up_to_the_hardest() -> void:
	var soft: AudioStreamWAV = AudioStreamWAV.new()
	var middle: AudioStreamWAV = AudioStreamWAV.new()
	var hard: AudioStreamWAV = AudioStreamWAV.new()
	_config.swings = [soft, middle, hard]
	var full: float = _config.swing_full_speed

	_audio.play_swing(Vector3.RIGHT * full * 0.1)
	assert_object(_swing_player().stream).is_same(soft)
	_audio.play_swing(Vector3.RIGHT * full * 0.5)
	assert_object(_swing_player().stream).is_same(middle)
	_audio.play_swing(Vector3.RIGHT * full * 3.0)
	assert_object(_swing_player().stream).is_same(hard)


func test_a_harder_shot_swings_louder_up_to_the_loudest() -> void:
	_config.swings = [AudioStreamWAV.new()]

	_audio.play_swing(Vector3.ZERO)
	var softest: float = _swing_player().volume_db
	_audio.play_swing(Vector3.BACK * _config.swing_full_speed * 2.0)
	var hardest: float = _swing_player().volume_db

	assert_float(softest).is_equal_approx(_config.swing_volume_min_db, 0.0001)
	assert_float(hardest).is_equal_approx(_config.swing_volume_max_db, 0.0001)


func test_a_shot_or_a_landing_with_no_sound_set_is_silent() -> void:
	_audio.play_swing(Vector3.RIGHT)
	_audio.play_thud(_hit(1.0, &""))

	assert_object(_swing_player().stream).is_null()
	assert_object(_thud_player().stream).is_null()


func test_a_real_ball_is_heard_rolling_and_goes_quiet_once_it_rests() -> void:
	var ball: Ball = _real_ball_on_a_floor()
	ball.shoot(Vector3.RIGHT * 2.0)

	await _step(20)
	await _hear(1)
	var rolling: float = _audio_of(ball).get_roll_volume()
	for step: int in MAX_STEPS:
		if ball.is_at_rest:
			break
		await _step(1)
	await _hear(10)

	assert_float(rolling).is_greater(0.0)
	assert_float(_audio_of(ball).get_roll_volume()).is_equal(0.0)


func test_a_real_ball_tells_the_surface_it_rolls_on() -> void:
	var ball: Ball = _real_ball_on_a_floor()
	ball.get_parent().get_child(0).set_meta(Collision3D.SURFACE_META, &"felt")
	ball.shoot(Vector3.RIGHT * 1.0)

	await _step(10)

	assert_str(ball.ground_surface).is_equal(&"felt")


func test_a_real_ball_swings_when_shot_and_knocks_on_a_wall() -> void:
	var ball: Ball = _real_ball_on_a_floor()
	var swing: AudioStreamPlayer = _audio_of(ball).get_node(^"Swing")
	var knock: AudioStreamPlayer = _audio_of(ball).get_node(^"Knock")
	var hits: Array[Collision3D] = []
	ball.wall_hit.connect(func(hit: Collision3D) -> void: hits.append(hit))

	ball.shoot(Vector3.RIGHT * 2.0)
	assert_object(swing.stream).is_not_null()
	assert_object(knock.stream).is_null()

	for step: int in MAX_STEPS:
		if not hits.is_empty():
			break
		await _step(1)
	assert_object(knock.stream).is_not_null()


## A ball from the game's scene, at rest on a floor with a wall 1 m to its right, with time
## sped up.
func _real_ball_on_a_floor() -> Ball:
	Engine.time_scale = TIME_SCALE
	Engine.physics_ticks_per_second = STEPS_PER_SECOND * TIME_SCALE
	var hole: Fixture = auto_free(Fixture.new())
	add_child(hole)
	hole.add_floor(Vector3.ZERO, Vector2(8.0, 2.0))
	hole.add_wall(Vector3(1.0, 0.1, 0.0), Vector3(0.1, 0.2, 2.0))
	var ball: Ball = BALL_SCENE.instantiate()
	ball.config = BallConfig.new()
	hole.add_child(ball)
	ball.place_at(Vector3(-1.0, ball.config.radius, 0.0))
	return ball


func _audio_of(ball: Ball) -> BallAudio:
	return ball.get_node(^"%Audio")


func _step(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


## Lets the sounds catch up with the ball: they move between frames, not physics steps.
func _hear(frames: int) -> void:
	for frame: int in frames:
		await get_tree().process_frame


func _sounds_with(roll: AudioStream, knock: AudioStream) -> BallSurfaceSounds:
	var sounds: BallSurfaceSounds = BallSurfaceSounds.new()
	sounds.roll = roll
	if knock != null:
		sounds.knocks.append(knock)
	return sounds


func _hit(speed: float, surface: StringName) -> Collision3D:
	var hit: Collision3D = Collision3D.new()
	hit.normal = Vector3.BACK
	hit.speed = speed
	hit.surface = surface
	return hit


## How loud the roll is once it has settled on a ball doing this.
func _roll_volume_at(speed: float, is_grounded: bool) -> float:
	_audio.follow(speed, is_grounded, &"")
	_audio._process(FADE)
	return _audio.get_roll_volume()


func _roll_player() -> AudioStreamPlayer:
	return _audio.get_node(^"Roll")


func _knock_player() -> AudioStreamPlayer:
	return _audio.get_node(^"Knock")


func _swing_player() -> AudioStreamPlayer:
	return _audio.get_node(^"Swing")


func _thud_player() -> AudioStreamPlayer:
	return _audio.get_node(^"Thud")
