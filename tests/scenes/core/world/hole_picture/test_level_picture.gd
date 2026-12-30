extends GdUnitTestSuite
## LevelPicture: it looks at a hole as the game does when a level opens, with the ball on the tee,
## under the level's sun or the game's usual one. What it draws is checked by eye.
## FRONT-07, ARC-35.

const Parameters := preload("res://scenes/core/world/biome/biome_shader_parameters.gd")
const HOLE_SCENE: PackedScene = preload("res://scenes/core/play/hole/hole.tscn")
const HOLE: String = "res://resources/core/holes/tower_stair.json"
const TOLERANCE: float = 0.0001

var _picture: LevelPicture
var _opened: Hole


func before_test() -> void:
	var screen: SubViewport = auto_free(SubViewport.new())
	screen.size = LevelPicture.SIZE
	add_child(screen)
	_opened = HOLE_SCENE.instantiate()
	screen.add_child(_opened)
	_opened.open_file(HOLE)
	_picture = auto_free(LevelPicture.new())
	add_child(_picture)
	_picture.show_hole(_opened.data)


func test_it_looks_at_the_hole_as_the_game_does_when_it_opens() -> void:
	var game: Camera3D = _opened.get_viewport().get_camera_3d()
	var camera: Camera3D = _picture.get_camera_3d()

	assert_float(camera.size).is_equal_approx(game.size, TOLERANCE)
	assert_float(camera.v_offset).is_equal_approx(game.v_offset, TOLERANCE)
	assert_that(camera.global_transform.is_equal_approx(game.global_transform)).is_equal(true)


func test_a_ball_like_the_one_of_the_game_is_on_the_tee() -> void:
	_picture.ball = _opened.ball

	_picture.draw_under(_opened.biome)

	var balls: Array[Node] = _picture.get_children().filter(
		func(node: Node) -> bool:
			return (
				node is MeshInstance3D and (node as MeshInstance3D).mesh == _opened.ball.shown.mesh
			)
	)
	assert_int(balls.size()).is_equal(1)
	var on_the_tee: Vector3 = _opened.build.tee.ball_position(_opened.ball.config.radius)
	assert_vector((balls[0] as Node3D).global_position).is_equal_approx(
		on_the_tee, Vector3.ONE * TOLERANCE
	)


func test_a_level_with_a_sun_of_its_own_is_drawn_under_it() -> void:
	_picture.environment = LevelEnvironmentConfig.new()
	_picture.environment.sun = SunConfig.new()
	_picture.environment.sun.direction_degrees = 120.0

	_picture.draw_under(_opened.biome)

	assert_vector(Parameters.read(Parameters.SUN_DIRECTION)).is_equal_approx(
		LevelSun.towards_sun(120.0, _picture.environment.sun.elevation_degrees),
		Vector3.ONE * TOLERANCE
	)


func test_what_a_level_leaves_out_of_its_environment_is_the_usual() -> void:
	_picture.draw_under(_opened.biome)

	var usual: SunConfig = _opened.environment.sun
	assert_vector(Parameters.read(Parameters.SUN_DIRECTION)).is_equal_approx(
		LevelSun.towards_sun(usual.direction_degrees, usual.elevation_degrees),
		Vector3.ONE * TOLERANCE
	)
