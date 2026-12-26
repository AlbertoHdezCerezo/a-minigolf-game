extends GdUnitTestSuite
## BiomeFileWatcher: it hands over the biome in a file, hands it over again when the file
## changes, and refuses a file that is no longer a biome, so the last good one stays.

const FOLDER: String = "user://test_biome_file_watcher"
const PATH: String = FOLDER + "/watched.json"

var _watcher: BiomeFileWatcher
var _biomes: Array[BiomeConfig] = []
var _reasons: Array[String] = []


func before_test() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	_biomes.clear()
	_reasons.clear()
	_watcher = auto_free(BiomeFileWatcher.new())
	_watcher.biome_changed.connect(func(biome: BiomeConfig) -> void: _biomes.append(biome))
	_watcher.biome_refused.connect(func(reason: String) -> void: _reasons.append(reason))
	add_child(_watcher)
	_write('{"version": 1, "palette": {"cup_color": "#000000"}}')


func after() -> void:
	DirAccess.remove_absolute(PATH)
	DirAccess.remove_absolute(FOLDER)


func test_watching_a_file_hands_its_biome_over_at_once() -> void:
	_watcher.watch(PATH)

	assert_int(_biomes.size()).is_equal(1)
	assert_that(_biomes[0].palette.cup_color).is_equal(Color.BLACK)


func test_a_changed_file_is_handed_over_again() -> void:
	_watcher.watch(PATH)

	_write('{"version": 1, "palette": {"cup_color": "#FFFFFF"}}')
	_watcher.check()

	assert_int(_biomes.size()).is_equal(2)
	assert_that(_biomes[1].palette.cup_color).is_equal(Color.WHITE)


func test_a_file_that_did_not_change_is_not_handed_over_again() -> void:
	_watcher.watch(PATH)

	_watcher.check()

	assert_int(_biomes.size()).is_equal(1)


func test_a_broken_file_is_refused_once_and_the_last_good_biome_stays() -> void:
	_watcher.watch(PATH)

	_write('{"version": 1, "palette": {"cup_color": "black"}}')
	_watcher.check()
	_watcher.check()

	assert_int(_biomes.size()).is_equal(1)
	assert_array(_reasons).has_size(1)
	assert_str(_reasons[0]).contains("cup_color")


func test_the_file_is_looked_at_as_time_passes() -> void:
	_watcher.interval = 0.05
	_watcher.watch(PATH)

	_write('{"version": 1, "palette": {"cup_color": "#FFFFFF"}}')
	await get_tree().create_timer(0.2).timeout

	assert_int(_biomes.size()).is_equal(2)


func test_nothing_is_watched_after_a_stop() -> void:
	_watcher.watch(PATH)
	_watcher.stop()

	_write('{"version": 1, "palette": {"cup_color": "#FFFFFF"}}')
	_watcher.check()

	assert_int(_biomes.size()).is_equal(1)


func _write(text: String) -> void:
	var file: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func test_a_file_that_is_not_there_is_refused() -> void:
	_watcher.watch(FOLDER + "/nowhere.json")

	assert_array(_biomes).is_empty()
	assert_int(_reasons.size()).is_equal(1)


func test_a_file_larger_than_any_biome_is_refused_without_being_read_whole() -> void:
	FileAccess.open(PATH, FileAccess.WRITE).store_string(" ".repeat(BiomeStore.MAX_FILE_BYTES + 64))

	_watcher.watch(PATH)

	assert_array(_biomes).is_empty()
	assert_str(_reasons[0]).contains("at most")
