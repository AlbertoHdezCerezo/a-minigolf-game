extends GdUnitTestSuite
## LevelPictureDrawer: a missing picture fills in place, one a frame and none while they are paused,
## the one asked for last first, and is a file from then on. What draws them goes away after the
## last, and the game shows its own biome, fog and sun afterwards. FRONT-07, ARC-35.

const Parameters := preload("res://scenes/core/world/biome/biome_shader_parameters.gd")
const HOLE_SCENE: PackedScene = preload("res://scenes/core/play/hole/hole.tscn")
const HOLE: StringName = &"tower_stair"
const HOLE_FILE: String = "res://resources/core/holes/tower_stair.json"
const FOG_HEIGHTS: Vector2 = Vector2(-1.0, -3.0)


## Remembers what it is asked to draw, and draws a plain image.
class FakeLevelPicture:
	extends LevelPicture

	var bakes: Array[HoleData] = []
	var drawn: Array[BiomeConfig] = []

	func show_hole(hole: HoleData) -> void:
		bakes.append(hole)
		super(hole)

	func draw_under(biome: BiomeConfig, picture_size: Vector2i = Vector2i.ZERO) -> Image:
		super(biome, picture_size)
		drawn.append(biome)
		return Image.create_empty(4, 8, false, Image.FORMAT_RGBA8)


var _library: LevelPictureLibrary
var _drawer: LevelPictureDrawer
## What every LevelPicture baked and drew.
var _bakes: Array[HoleData] = []
var _drawn: Array[BiomeConfig] = []


func before_test() -> void:
	_bakes = []
	_drawn = []
	_library = LevelPictureLibrary.new(create_temp_dir("shipped"), create_temp_dir("saved"))
	_drawer = auto_free(LevelPictureDrawer.new())
	_drawer.library = _library
	_drawer.make_level_picture = _make_level_picture
	add_child(_drawer)
	# The tests say when a frame passes.
	_drawer.set_process(false)


func after_test() -> void:
	clean_temp_dir()


func test_a_missing_picture_is_there_at_once_and_fills_in_place() -> void:
	var picture: Texture2D = _library.picture_of(_level(&"moon_harbour"))
	assert_int(picture.get_width()).is_equal(0)

	_pass_frames(1)

	assert_int(picture.get_width()).is_equal(4)


func test_it_is_drawn_only_the_first_time() -> void:
	_library.picture_of(_level(&"moon_harbour"))
	_pass_frames(1)

	var again: Texture2D = _library.picture_of(_level(&"moon_harbour"))
	_pass_frames(2)

	assert_int(again.get_width()).is_equal(4)
	assert_int(_drawn.size()).is_equal(1)


func test_asked_for_twice_before_its_turn_it_is_drawn_once() -> void:
	var first: Texture2D = _library.picture_of(_level(&"moon_harbour"))
	var second: Texture2D = _library.picture_of(_level(&"moon_harbour"))

	_pass_frames(2)

	assert_object(second).is_same(first)
	assert_int(_drawn.size()).is_equal(1)


func test_one_is_drawn_in_each_frame() -> void:
	_library.picture_of(_level(&"moon_harbour"))
	_library.picture_of(_level(&"coral_cliff"))

	_pass_frames(1)
	assert_int(_drawn.size()).is_equal(1)

	_pass_frames(1)
	assert_int(_drawn.size()).is_equal(2)


func test_the_one_asked_for_last_is_drawn_first() -> void:
	var first: Texture2D = _library.picture_of(_level(&"moon_harbour"))
	var last: Texture2D = _library.picture_of(_level(&"coral_cliff"))
	_pass_frames(1)
	assert_int(last.get_width()).is_equal(4)
	assert_int(first.get_width()).is_equal(0)


func test_levels_on_the_same_hole_bake_it_once() -> void:
	_library.picture_of(_level(&"moon_harbour"))
	_library.picture_of(_level(&"coral_cliff"))

	_pass_frames(2)

	assert_int(_bakes.size()).is_equal(1)


func test_asked_for_one_a_frame_they_bake_their_hole_once() -> void:
	_library.picture_of(_level(&"moon_harbour"))
	_pass_frames(1)
	_library.picture_of(_level(&"coral_cliff"))
	_pass_frames(1)

	assert_int(_drawn.size()).is_equal(2)
	assert_int(_bakes.size()).is_equal(1)


func test_one_outdated_before_its_turn_is_not_drawn() -> void:
	_library.biomes = BiomeLibrary.new(PackedStringArray([create_temp_dir("biomes")]))
	_library.biomes.save(&"own", BiomeLibrary.new().read(&"moon_harbour").value)
	_library.picture_of(_level(&"own"))

	_library.biomes.save(&"own", BiomeLibrary.new().read(&"coral_cliff").value)
	_pass_frames(2)

	assert_int(_drawn.size()).is_equal(0)


func test_none_is_drawn_while_they_are_paused() -> void:
	_drawer.is_paused = true
	_library.picture_of(_level(&"moon_harbour"))
	_pass_frames(2)
	assert_int(_drawn.size()).is_equal(0)

	_drawer.is_paused = false
	_pass_frames(1)

	assert_int(_drawn.size()).is_equal(1)


func test_what_draws_them_goes_away_after_the_last() -> void:
	_library.picture_of(_level(&"moon_harbour"))
	_library.picture_of(_level(&"coral_cliff"))
	_pass_frames(1)
	assert_int(_drawer.get_child_count()).is_equal(1)

	_pass_frames(60)

	assert_int(_drawer.get_child_count()).is_equal(0)


func test_what_draws_them_goes_away_when_a_level_is_played() -> void:
	_library.picture_of(_level(&"moon_harbour"))
	_library.picture_of(_level(&"coral_cliff"))
	_pass_frames(1)

	_drawer.is_paused = true

	assert_int(_drawer.get_child_count()).is_equal(0)


func test_a_level_with_no_biome_is_drawn_in_that_of_its_hole() -> void:
	var hole: HoleData = HoleData.store.load_from(HOLE_FILE).value
	var own: BiomeConfig = BiomeLibrary.new().read(hole.biome).value

	_library.picture_of(_level(&""))
	_pass_frames(1)

	assert_that(BiomeFormat.values_of(_drawn[0])).is_equal(BiomeFormat.values_of(own))


func test_a_level_whose_hole_is_not_there_has_none_and_the_others_are_drawn() -> void:
	var lost: Level = _level(&"moon_harbour")
	lost.hole = &"not_there"
	assert_object(_library.picture_of(lost)).is_null()
	var other: Texture2D = _library.picture_of(_level(&"coral_cliff"))

	_pass_frames(1)

	assert_int(other.get_width()).is_equal(4)


func test_the_game_shows_its_own_biome_fog_and_sun_afterwards() -> void:
	var hole: Hole = auto_free(HOLE_SCENE.instantiate())
	add_child(hole)
	hole.open_file(HOLE_FILE)
	hole.show_behind_menu(0.0, FOG_HEIGHTS, 1.0, 0.0)
	_drawer.hole = hole
	# The shaders are told where the ball is in every frame, and it was put on the tee in this one.
	await get_tree().process_frame
	await get_tree().process_frame
	var before: Dictionary = _what_the_shaders_were_told()
	var sunny: Level = _level(&"coral_cliff")
	sunny.environment = LevelEnvironmentConfig.new()
	sunny.environment.sun = SunConfig.new()
	sunny.environment.sun.direction_degrees = 120.0

	_library.picture_of(sunny)
	_pass_frames(1)
	await get_tree().process_frame

	assert_int(_drawn.size()).is_equal(1)
	assert_that(_what_the_shaders_were_told()).is_equal(before)


func _level(biome: StringName) -> Level:
	var level := Level.new()
	level.id = StringName("in_%s" % biome)
	level.hole = HOLE
	level.biome = biome
	return level


func _pass_frames(count: int) -> void:
	for frame: int in count:
		_drawer.notification(Node.NOTIFICATION_PROCESS)


func _make_level_picture() -> LevelPicture:
	var level_picture := FakeLevelPicture.new()
	level_picture.bakes = _bakes
	level_picture.drawn = _drawn
	return level_picture


func _what_the_shaders_were_told() -> Dictionary:
	var told: Dictionary = {}
	for parameter: StringName in Parameters.ALL:
		told[parameter] = Parameters.read(parameter)
	return told
