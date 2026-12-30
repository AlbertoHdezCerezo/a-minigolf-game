extends GdUnitTestSuite
## WaterFeedback: a fall into the water is answered by a splash on its surface, the thing
## seen sinking in its mirror and the player of its sound.

const BALL_SCENE: PackedScene = preload("res://scenes/core/world/ball/ball.tscn")
const HEIGHT: float = -0.03
const TOLERANCE: float = 0.0005
const UNDERSIDE: float = -1.0
## The player of the splash's sound, from the water.
const SOUND: NodePath = ^"Feedback/Fall/Sound/Player"

var _water: Water
var _feedback: WaterFeedback
var _fallen: Ball


func before_test() -> void:
	var baker := TileWaterBaker.new(CourseGridData.new())
	baker.add(0, Vector2i.ZERO, UNDERSIDE)
	_water = baker.bake([])[0]
	add_child(_water)
	auto_free(_water)
	_feedback = _water.get_node(^"Feedback")
	_fallen = BALL_SCENE.instantiate()
	add_child(_fallen)
	auto_free(_fallen)
	# Beside the water's sensor: these falls are told, not found.
	_fallen.freeze = true
	_fallen.position = Vector3(0.05, HEIGHT, 5.0)


func test_its_subject_is_the_water() -> void:
	assert_object(_feedback.subject).is_same(_water)


func test_a_fall_splashes_where_the_thing_is() -> void:
	var surface: MeshInstance3D = _water.get_node("%Surface")

	_feedback.fall_in(_fallen, Vector3.DOWN)

	var splash: Vector4 = surface.get_instance_shader_parameter(&"splash")
	assert_float(splash.x).is_equal_approx(0.05, TOLERANCE)
	assert_float(splash.y).is_equal_approx(5.0, TOLERANCE)
	assert_float(splash.z).is_greater_equal(0.0)


func test_a_fall_shows_the_thing_under_the_water() -> void:
	var sunk: MeshInstance3D = _water.get_node("%Sunk")

	_feedback.fall_in(_fallen, Vector3.DOWN)

	var place: Vector3 = sunk.get_instance_shader_parameter(&"moved")
	assert_bool(sunk.visible).is_true()
	assert_vector(place).is_equal_approx(_fallen.position, Vector3.ONE * TOLERANCE)


func test_what_sinks_goes_under_at_the_height_of_the_water() -> void:
	var sinking: WaterSinkFeedbackChannel = _water.get_node(^"Feedback/Fall/Sinking")

	assert_float(sinking.water_height).is_equal_approx(HEIGHT, TOLERANCE)


func test_a_fall_is_heard() -> void:
	var player: ContactSoundPlayer = _water.get_node(SOUND)

	_feedback.fall_in(_fallen, Vector3.DOWN * 2.0)

	assert_int(player.state).is_equal(ContactSoundPlayer.State.BURST)
