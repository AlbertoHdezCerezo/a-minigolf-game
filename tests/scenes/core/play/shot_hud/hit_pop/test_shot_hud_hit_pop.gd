extends GdUnitTestSuite
## ShotHudHitPop: the pop played by hand on its scene with a fresh config, its time moved on by
## hand, checked by whether it plays and shows and by what it tells its shader: the particles
## grow, stretch while they fly, fly out, shorten and fade; a softer shot pops smaller; a
## changed config shows at once. SHOT-08, ART-04, ARC-13, DBG-01.

const POP_SCENE: PackedScene = preload(
	"res://scenes/core/play/shot_hud/hit_pop/shot_hud_hit_pop.tscn"
)
const TOLERANCE: float = 0.0001

var _pop: ShotHudHitPop
var _config: ShotHudConfig
var _finished: Array[bool] = []


func before_test() -> void:
	_config = ShotHudConfig.new()
	_config.pop_length = 0.02
	_config.pop_travel = 0.08
	_config.pop_soft_share = 0.5
	_config.pop_stretch = 1.0
	_config.pop_flight_time = 0.2
	_config.pop_hold_time = 0.1
	_config.pop_fade_time = 0.2
	_pop = auto_free(POP_SCENE.instantiate())
	_pop.config = _config
	add_child(_pop)
	_finished = []
	_pop.finished.connect(func() -> void: _finished.append(true))


func test_it_shows_nothing_and_does_not_run_until_it_is_played() -> void:
	assert_bool(_pop.is_playing()).is_false()
	assert_bool(_pop.visible).is_false()
	assert_bool(_pop.is_processing()).is_false()


func test_playing_it_shows_the_pop_along_the_shot() -> void:
	_pop.play(Vector3.LEFT, 1.0)

	assert_bool(_pop.is_playing()).is_true()
	assert_bool(_pop.visible).is_true()
	assert_bool(_pop.is_processing()).is_true()
	var direction: Vector3 = _material().get_shader_parameter(&"shot_direction")
	assert_vector(direction).is_equal(Vector3.LEFT)


func test_it_ends_by_itself_when_its_time_is_up() -> void:
	_pop.play(Vector3.LEFT, 1.0)

	_pop._process(0.49)

	assert_bool(_pop.is_playing()).is_true()
	assert_array(_finished).is_empty()

	_pop._process(0.02)

	assert_bool(_pop.is_playing()).is_false()
	assert_bool(_pop.visible).is_false()
	assert_bool(_pop.is_processing()).is_false()
	assert_int(_finished.size()).is_equal(1)


func test_stopping_it_hides_it_without_saying_it_finished() -> void:
	_pop.play(Vector3.LEFT, 1.0)

	_pop.stop()

	assert_bool(_pop.is_playing()).is_false()
	assert_bool(_pop.visible).is_false()
	assert_array(_finished).is_empty()


func test_the_particles_start_with_no_length_and_are_stretched_while_they_fly() -> void:
	_pop.play(Vector3.LEFT, 1.0)

	assert_float(_read(&"length_now")).is_equal(0.0)

	_pop._process(ShotHudHitPop.POP_IN_TIME)

	assert_float(_read(&"length_now")).is_greater(0.02)


func test_the_particles_are_their_own_length_once_they_have_flown() -> void:
	_pop.play(Vector3.LEFT, 1.0)

	_pop._process(0.25)

	assert_float(_read(&"length_now")).is_equal_approx(0.02, TOLERANCE)
	assert_float(_read(&"flown")).is_equal_approx(
		0.08 + ShotHudHitPop.DRIFT_SPEED * 0.25, TOLERANCE
	)
	assert_float(_read(&"opacity")).is_equal(1.0)


func test_the_particles_shorten_and_fade_at_the_end() -> void:
	_pop.play(Vector3.LEFT, 1.0)

	_pop._process(0.4)

	# Half way through the fade.
	assert_float(_read(&"length_now")).is_less(0.02)
	assert_float(_read(&"opacity")).is_equal_approx(0.75, TOLERANCE)


func test_a_softer_shot_pops_smaller_and_less_far() -> void:
	_pop.play(Vector3.LEFT, 0.0)

	_pop._process(0.25)

	assert_float(_read(&"length_now")).is_equal_approx(0.01, TOLERANCE)
	assert_float(_read(&"flown")).is_equal_approx(
		0.04 + ShotHudHitPop.DRIFT_SPEED * 0.25, TOLERANCE
	)


func test_a_changed_config_value_shows_as_it_plays() -> void:
	_pop.play(Vector3.LEFT, 1.0)

	_config.pop_count = 8
	_config.pop_inner_share = 0.5
	_pop._process(0.1)

	var count: int = _material().get_shader_parameter(&"count")
	assert_int(count).is_equal(8)
	assert_float(_read(&"inner_share")).is_equal(0.5)


func _material() -> ShaderMaterial:
	var material: ShaderMaterial = _pop.material_override
	return material


func _read(parameter: StringName) -> float:
	var value: float = _material().get_shader_parameter(parameter)
	return value
