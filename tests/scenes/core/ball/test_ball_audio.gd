extends GdUnitTestSuite
## BallAudio: a real ball shot on a small floor with a wall, checked by what its players are
## made to play. BALL-06, ARC-09.

const Fixture := preload("res://tests/scenes/core/ball/test_ball_fixture.gd")
const BALL_SCENE: PackedScene = preload("res://scenes/core/ball/ball.tscn")
## How much faster than real time the shots run, as in the ball's own spec.
const TIME_SCALE: int = 20
const STEPS_PER_SECOND: int = 60
const MAX_STEPS: int = 1200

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


func after_test() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = STEPS_PER_SECOND


func test_the_roll_is_heard_while_the_ball_rolls_and_gone_once_it_rests() -> void:
	_ball.shoot(Vector3.LEFT * 2.0)

	await _step(20)
	await _hear(1)
	var rolling: float = _player(^"%Roll").get_volume()
	await _step_until(func() -> bool: return _ball.is_at_rest)
	await _hear(20)

	assert_float(rolling).is_greater(0.0)
	assert_float(_player(^"%Roll").get_volume()).is_equal(0.0)
	assert_int(_player(^"%Roll").state).is_equal(ContactSoundPlayer.State.SILENT)


func test_a_reset_mid_roll_ends_the_roll_without_waiting_as_over_a_hop() -> void:
	_ball.shoot(Vector3.LEFT * 2.0)
	await _step(20)
	await _hear(1)

	_ball.place_at(Vector3(-1.0, _ball.config.radius, 0.0))
	await _step(2)

	assert_int(_player(^"%Roll").state).is_equal(ContactSoundPlayer.State.FOLLOWING)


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

	assert_object(_player(^"%Roll").sound).is_same(sand_roll)
	_ball_material().contacts.erase(sand)


func test_a_shot_swings_harder_the_faster_it_is() -> void:
	var swing: MaterialContactSoundTones = (_ball.get_node(^"%Audio") as BallAudio).swing

	_ball.shoot(Vector3.LEFT * swing.full_contact_speed * 0.1)
	var soft: ContactSound = _player(^"%Swing").sound
	await _step_until(func() -> bool: return _ball.is_at_rest)
	_ball.shoot(Vector3.LEFT * swing.full_contact_speed)

	assert_int(_player(^"%Swing").state).is_equal(ContactSoundPlayer.State.BURST)
	assert_object(soft).is_same(swing.sounds[0])
	assert_object(_player(^"%Swing").sound).is_same(swing.sounds[-1])


func test_a_wall_hit_knocks_while_the_roll_goes_on() -> void:
	var hits: Array[Collision3D] = []
	_ball.wall_hit.connect(func(hit: Collision3D) -> void: hits.append(hit))

	_ball.shoot(Vector3.RIGHT * 2.0)
	assert_int(_player(^"%Knock").state).is_equal(ContactSoundPlayer.State.SILENT)
	await _step_until(func() -> bool: return not hits.is_empty())

	assert_int(_player(^"%Knock").state).is_equal(ContactSoundPlayer.State.BURST)
	assert_int(_player(^"%Roll").state).is_not_equal(ContactSoundPlayer.State.SILENT)


func test_a_landing_with_no_thud_set_is_silent() -> void:
	var landing: Collision3D = Collision3D.new()
	landing.speed = 2.0
	landing.collider = _floor()

	(_ball.get_node(^"%Audio") as BallAudio).play_thud(landing)

	assert_int(_player(^"%Thud").state).is_equal(ContactSoundPlayer.State.SILENT)


func _player(path: NodePath) -> ContactSoundPlayer:
	return _ball.get_node(path)


func _ball_material() -> SoundMaterial:
	return (_ball.get_node(^"%Audio") as BallAudio).source.material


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


## Lets the sounds catch up with the ball: they move between frames, not physics steps.
func _hear(frames: int) -> void:
	for frame: int in frames:
		await get_tree().process_frame
