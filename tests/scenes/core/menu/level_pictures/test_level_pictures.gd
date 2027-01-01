extends GdUnitTestSuite
## LevelPictures: a picture is there at once and fills in place, one a frame and none while they are
## paused, the one asked for last first. It is drawn once, and again when the file of its hole or
## its biome changes. Only the ones asked for last are kept, and the game shows its own biome, fog
## and sun afterwards. FRONT-07, ARC-35.

const Parameters := preload("res://scenes/core/world/biome/biome_shader_parameters.gd")
const HOLE_SCENE: PackedScene = preload("res://scenes/core/play/hole/hole.tscn")
const HOLE: StringName = &"tower_stair"
const HOLE_FILE: String = "res://resources/core/holes/tower_stair.json"
const FOG_HEIGHTS: Vector2 = Vector2(-1.0, -3.0)


## Remembers what it is asked to draw, and draws a plain image.
class FakeDrawer:
	extends LevelPicture

	var bakes: int = 0
	var drawn: Array[BiomeConfig] = []

	func show_hole(hole: HoleData) -> void:
		bakes += 1
		super(hole)

	func draw_under(biome: BiomeConfig, picture_size: Vector2i = Vector2i.ZERO) -> Image:
		super(biome, picture_size)
		drawn.append(biome)
		return Image.create_empty(4, 8, false, Image.FORMAT_RGBA8)


var _pictures: LevelPictures
var _drawer: FakeDrawer


func before_test() -> void:
	_pictures = auto_free(LevelPictures.new())
	_pictures.drawer.free()
	_drawer = FakeDrawer.new()
	_pictures.drawer = _drawer
	add_child(_pictures)
	# The tests say when a frame passes.
	_pictures.set_process(false)


func test_a_picture_is_there_at_once_and_fills_in_place() -> void:
	var picture: Texture2D = _pictures.picture_of(_level(&"moon_harbour"))
	assert_int(picture.get_width()).is_equal(0)

	_pass_frames(1)

	assert_int(picture.get_width()).is_equal(4)


func test_one_is_drawn_in_each_frame() -> void:
	_pictures.picture_of(_level(&"moon_harbour"))
	_pictures.picture_of(_level(&"coral_cliff"))

	_pass_frames(1)
	assert_int(_drawer.drawn.size()).is_equal(1)

	_pass_frames(1)
	assert_int(_drawer.drawn.size()).is_equal(2)


func test_it_is_drawn_once_and_levels_that_look_the_same_share_it() -> void:
	var first: Texture2D = _pictures.picture_of(_level(&"moon_harbour"))
	_pass_frames(2)

	var second: Texture2D = _pictures.picture_of(_level(&"moon_harbour"))
	_pass_frames(2)

	assert_object(second).is_same(first)
	assert_int(_drawer.drawn.size()).is_equal(1)


func test_a_level_with_another_sun_has_a_picture_of_its_own() -> void:
	var sunny: Level = _level(&"moon_harbour")
	sunny.environment = LevelEnvironmentConfig.new()
	sunny.environment.sun = SunConfig.new()

	assert_object(_pictures.picture_of(sunny)).is_not_same(
		_pictures.picture_of(_level(&"moon_harbour"))
	)


func test_the_one_asked_for_last_is_drawn_first() -> void:
	var first: Texture2D = _pictures.picture_of(_level(&"moon_harbour"))
	var last: Texture2D = _pictures.picture_of(_level(&"coral_cliff"))
	_pass_frames(1)
	assert_int(last.get_width()).is_equal(4)
	assert_int(first.get_width()).is_equal(0)


func test_only_the_ones_asked_for_last_are_kept() -> void:
	var oldest: Texture2D = _pictures.picture_of(_level_in_the_sun(0))
	var asked_again: Texture2D = _pictures.picture_of(_level_in_the_sun(1))
	for index: int in range(2, LevelPictures.MAX_KEPT):
		_pictures.picture_of(_level_in_the_sun(index))
	assert_object(_pictures.picture_of(_level_in_the_sun(0))).is_same(oldest)
	_pictures.picture_of(_level_in_the_sun(1))

	for index: int in LevelPictures.MAX_KEPT - 1:
		_pictures.picture_of(_level_in_the_sun(LevelPictures.MAX_KEPT + index))

	assert_object(_pictures.picture_of(_level_in_the_sun(1))).is_same(asked_again)
	assert_object(_pictures.picture_of(_level_in_the_sun(0))).is_not_same(oldest)


func test_one_no_longer_kept_is_not_drawn() -> void:
	for index: int in LevelPictures.MAX_KEPT + 1:
		_pictures.picture_of(_level_in_the_sun(index))

	_pass_frames(LevelPictures.MAX_KEPT + 1)

	assert_int(_drawer.drawn.size()).is_equal(LevelPictures.MAX_KEPT)


func test_levels_on_the_same_hole_bake_it_once() -> void:
	_pictures.picture_of(_level(&"moon_harbour"))
	_pictures.picture_of(_level(&"coral_cliff"))

	_pass_frames(2)

	assert_int(_drawer.bakes).is_equal(1)


func test_none_is_drawn_while_they_are_paused() -> void:
	_pictures.is_paused = true
	_pictures.picture_of(_level(&"moon_harbour"))
	_pass_frames(2)
	assert_int(_drawer.drawn.size()).is_equal(0)

	_pictures.is_paused = false
	_pass_frames(1)

	assert_int(_drawer.drawn.size()).is_equal(1)


func test_a_level_with_no_biome_is_drawn_in_that_of_its_hole() -> void:
	var hole: HoleData = HoleData.store.load_from(HOLE_FILE).value
	var own: BiomeConfig = BiomeLibrary.new().read(hole.biome).value

	_pictures.picture_of(_level(&""))
	_pass_frames(1)

	assert_that(BiomeFormat.values_of(_drawer.drawn[0])).is_equal(BiomeFormat.values_of(own))


func test_a_changed_biome_is_drawn_again_with_nothing_else_to_do() -> void:
	_pictures.biomes = BiomeLibrary.new(PackedStringArray([create_temp_dir("biomes")]))
	_pictures.biomes.save(&"mine", BiomeLibrary.new().read(&"moon_harbour").value)
	_pictures.picture_of(_level(&"mine"))
	_pass_frames(1)

	_pictures.biomes.save(&"mine", BiomeLibrary.new().read(&"coral_cliff").value)
	_play_a_level()
	_pass_frames(2)

	assert_int(_drawer.drawn.size()).is_equal(2)
	assert_int(_drawer.bakes).is_equal(1)


func test_a_changed_hole_is_drawn_again_with_nothing_else_to_do() -> void:
	_pictures.holes = HoleLibrary.new(PackedStringArray([create_temp_dir("holes")]))
	var hole: HoleData = HoleData.store.load_from(HOLE_FILE).value
	_pictures.holes.save(&"mine", hole)
	var level: Level = _level(&"moon_harbour")
	level.hole = &"mine"
	_pictures.picture_of(level)
	_pass_frames(1)

	hole.ground_depth -= 1
	_pictures.holes.save(&"mine", hole)
	_play_a_level()
	_pass_frames(2)

	assert_int(_drawer.drawn.size()).is_equal(2)
	assert_int(_drawer.bakes).is_equal(2)


func test_a_level_whose_hole_is_not_there_stays_empty_and_the_others_are_drawn() -> void:
	var lost: Level = _level(&"moon_harbour")
	lost.hole = &"not_there"
	var empty: Texture2D = _pictures.picture_of(lost)
	var other: Texture2D = _pictures.picture_of(_level(&"coral_cliff"))

	_pass_frames(2)

	assert_int(empty.get_width()).is_equal(0)
	assert_int(other.get_width()).is_equal(4)


func test_the_game_shows_its_own_biome_fog_and_sun_afterwards() -> void:
	var hole: Hole = auto_free(HOLE_SCENE.instantiate())
	add_child(hole)
	hole.open_file(HOLE_FILE)
	hole.show_behind_menu(0.0, FOG_HEIGHTS, 1.0, 0.0)
	_pictures.hole = hole
	# The shaders are told where the ball is in every frame, and it was put on the tee in this one.
	await get_tree().process_frame
	await get_tree().process_frame
	var before: Dictionary = _what_the_shaders_were_told()
	var sunny: Level = _level(&"coral_cliff")
	sunny.environment = LevelEnvironmentConfig.new()
	sunny.environment.sun = SunConfig.new()
	sunny.environment.sun.direction_degrees = 120.0

	_pictures.picture_of(sunny)
	_pass_frames(1)
	await get_tree().process_frame

	assert_int(_drawer.drawn.size()).is_equal(1)
	assert_that(_what_the_shaders_were_told()).is_equal(before)


func _level(biome: StringName) -> Level:
	var level := Level.new()
	level.hole = HOLE
	level.biome = biome
	return level


## Each [param index] has a picture of its own.
func _level_in_the_sun(index: int) -> Level:
	var level: Level = _level(&"moon_harbour")
	level.environment = LevelEnvironmentConfig.new()
	level.environment.sun = SunConfig.new()
	level.environment.sun.direction_degrees = index
	return level


func _pass_frames(count: int) -> void:
	for frame: int in count:
		_pictures.notification(Node.NOTIFICATION_PROCESS)


func _play_a_level() -> void:
	_pictures.is_paused = true
	_pictures.is_paused = false


func _what_the_shaders_were_told() -> Dictionary:
	var told: Dictionary = {}
	for parameter: StringName in Parameters.ALL:
		told[parameter] = Parameters.read(parameter)
	return told
