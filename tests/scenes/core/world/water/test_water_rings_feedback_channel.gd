extends GdUnitTestSuite
## WaterRingsFeedbackChannel: it tells the surface's shader where the splash is, how strong
## and which way it leans, ages it, and stills the water when its rings are gone.

const SURFACE: ShaderMaterial = preload("res://scenes/core/world/water/water_surface.tres")
const TOLERANCE: float = 0.0005

var _water: Node3D
var _surface: MeshInstance3D
var _rings: WaterRingsFeedbackChannel


func before_test() -> void:
	_water = auto_free(Node3D.new())
	add_child(_water)
	_water.position = Vector3(1.0, 0.0, 2.0)
	_surface = MeshInstance3D.new()
	_surface.material_override = SURFACE
	_water.add_child(_surface)
	_rings = WaterRingsFeedbackChannel.new()
	_rings.surface = _surface
	_water.add_child(_rings)


func test_a_splash_shows_where_the_thing_fell_in_the_water() -> void:
	_rings.play(_fall(Vector3(1.5, 0.0, 2.25), Vector3.DOWN))

	var splash: Vector4 = _splash()
	assert_float(splash.x).is_equal_approx(0.5, TOLERANCE)
	assert_float(splash.y).is_equal_approx(0.25, TOLERANCE)
	assert_float(splash.z).is_equal_approx(0.0, TOLERANCE)
	assert_bool(_rings.is_processing()).is_true()


func test_a_splash_is_as_strong_as_the_fall_is_fast_between_its_limits() -> void:
	_rings.speeds = FeedbackSpeeds.new()
	_rings.speeds.full_speed = 2.0

	_rings.play(_fall(Vector3.ZERO, Vector3.DOWN * 0.0001))
	var weakest: float = _splash().w
	_rings.play(_fall(Vector3.ZERO, Vector3.DOWN))
	var half: float = _splash().w
	_rings.play(_fall(Vector3.ZERO, Vector3.DOWN * 50.0))
	var strongest: float = _splash().w

	assert_float(weakest).is_equal_approx(_rings.min_strength, TOLERANCE)
	assert_float(half).is_equal_approx(_rings.max_strength * 0.5, TOLERANCE)
	assert_float(strongest).is_equal_approx(_rings.max_strength, TOLERANCE)


func test_a_splash_leans_the_way_the_thing_moved_over_the_water() -> void:
	var full: float = _rings.full_lean_speed

	_rings.play(_fall(Vector3.ZERO, Vector3(full * 0.5, -3.0, 0.0)))
	var half: Vector2 = _heading()
	_rings.play(_fall(Vector3.ZERO, Vector3(0.0, -3.0, full * 4.0)))
	var whole: Vector2 = _heading()
	_rings.play(_fall(Vector3.ZERO, Vector3.DOWN))
	var none: Vector2 = _heading()

	assert_vector(half).is_equal_approx(Vector2(0.5, 0.0), Vector2.ONE * TOLERANCE)
	assert_vector(whole).is_equal_approx(Vector2(0.0, 1.0), Vector2.ONE * TOLERANCE)
	assert_vector(none).is_equal_approx(Vector2.ZERO, Vector2.ONE * TOLERANCE)


func test_a_splash_grows_older() -> void:
	_rings.play(_fall(Vector3.ZERO, Vector3.DOWN))

	_rings._process(0.25)

	assert_float(_splash().z).is_equal_approx(0.25, TOLERANCE)


func test_the_water_is_still_when_the_rings_are_gone() -> void:
	_rings.play(_fall(Vector3.ZERO, Vector3.DOWN))

	_rings._process(60.0)

	assert_float(_splash().z).is_less(0.0)
	assert_bool(_rings.is_processing()).is_false()


func test_a_splash_that_is_stopped_is_gone_at_once() -> void:
	_rings.play(_fall(Vector3.ZERO, Vector3.DOWN))

	_rings.stop()

	assert_float(_splash().z).is_less(0.0)
	assert_bool(_rings.is_processing()).is_false()


func _fall(point: Vector3, velocity: Vector3) -> FeedbackCue:
	var feedback_cue := FeedbackCue.new()
	feedback_cue.subject = _water
	feedback_cue.point = point
	feedback_cue.direction = velocity.normalized()
	feedback_cue.speed = velocity.length()
	return feedback_cue


func _splash() -> Vector4:
	var splash: Vector4 = _surface.get_instance_shader_parameter(&"splash")
	return splash


func _heading() -> Vector2:
	var heading: Vector2 = _surface.get_instance_shader_parameter(&"splash_heading")
	return heading
