extends GdUnitTestSuite
## SavedSettings: a new player hears everything in full; what they choose is saved at once and is
## there the next time; and a file that is missing or cannot be read counts as a new player's, and
## is set aside before another takes its place. SAVE-04, SND-05, PLAT-12, ARC-42.

const SavedFolder := preload("res://tests/utils/scripts/saved_folder.gd")
const FOLDER: String = "user://test_saved_settings"
const FILE: String = FOLDER + "/player.json"
const MUSIC: PlayerSettings.Sound = PlayerSettings.Sound.MUSIC
const NATURE: PlayerSettings.Sound = PlayerSettings.Sound.NATURE

var _saved: SavedSettings


func before_test() -> void:
	_saved = SavedSettings.new(FOLDER)


func after_test() -> void:
	SavedFolder.remove(FOLDER)


func test_a_new_player_hears_everything_in_full() -> void:
	for sound: PlayerSettings.Sound in PlayerSettings.Sound.values():
		assert_int(_saved.get_volume(sound)).is_equal(PlayerSettings.FULL_VOLUME)


func test_a_volume_is_there_the_next_time_and_changes_no_other() -> void:
	_saved.set_volume(MUSIC, 2)

	var again := SavedSettings.new(FOLDER)
	assert_int(again.get_volume(MUSIC)).is_equal(2)
	assert_int(again.get_volume(NATURE)).is_equal(PlayerSettings.FULL_VOLUME)


func test_a_volume_stays_between_off_and_full() -> void:
	_saved.set_volume(MUSIC, -3)
	assert_int(_saved.get_volume(MUSIC)).is_equal(0)

	_saved.set_volume(MUSIC, 99)
	assert_int(_saved.get_volume(MUSIC)).is_equal(PlayerSettings.FULL_VOLUME)


func test_it_says_which_sound_changed_and_only_when_it_did() -> void:
	var changes: Array[PlayerSettings.Sound] = []
	_saved.volume_changed.connect(func(sound: PlayerSettings.Sound) -> void: changes.append(sound))

	_saved.set_volume(MUSIC, 2)
	_saved.set_volume(MUSIC, 2)

	assert_array(changes).contains_exactly([MUSIC])


func test_a_new_player_has_picked_no_language() -> void:
	assert_str(_saved.language).is_empty()


func test_a_language_is_there_the_next_time_and_changes_no_volume() -> void:
	_saved.set_volume(MUSIC, 2)
	_saved.language = &"de"

	var again := SavedSettings.new(FOLDER)
	assert_str(again.language).is_equal("de")
	assert_int(again.get_volume(MUSIC)).is_equal(2)


func test_it_says_when_the_language_changed_and_only_when_it_did() -> void:
	var changes: Array[StringName] = []
	_saved.language_changed.connect(func() -> void: changes.append(_saved.language))

	_saved.language = &"de"
	_saved.language = &"de"

	assert_array(changes).contains_exactly([&"de"])


func test_a_file_that_cannot_be_read_is_a_new_player_and_is_kept_aside() -> void:
	_write("not the settings")

	assert_int(_saved.get_volume(MUSIC)).is_equal(PlayerSettings.FULL_VOLUME)
	_saved.set_volume(MUSIC, 1)

	assert_int(SavedSettings.new(FOLDER).get_volume(MUSIC)).is_equal(1)
	assert_str(FileAccess.get_file_as_string(FILE + FileLibrary.SET_ASIDE)).is_equal(
		"not the settings"
	)


func test_a_volume_left_out_is_that_of_a_new_player() -> void:
	_write('{"version": 1, "volumes": {"music": 3}}')

	assert_int(_saved.get_volume(MUSIC)).is_equal(3)
	assert_int(_saved.get_volume(NATURE)).is_equal(PlayerSettings.FULL_VOLUME)


func test_wrong_settings_are_refused_with_a_reason(
	text: String,
	reason: String,
	_test_parameters := [
		['{"version": 2}', "version 1"],
		['{"version": 1, "sound": 3}', "hold only"],
		['{"version": 1, "volumes": 3}', "is an object"],
		['{"version": 1, "volumes": {"birds": 3}}', "volumes holds only"],
		['{"version": 1, "volumes": {"music": 6}}', "music is a whole number"],
		['{"version": 1, "volumes": {"music": 1.5}}', "music is a whole number"],
		['{"version": 1, "volumes": {"music": "loud"}}', "music is a whole number"],
		['{"version": 1, "language": "xx"}', "language is one of"],
		['{"version": 1, "language": 3}', "language is a text"],
	]
) -> void:
	var parsed: Parsed = PlayerSettings.store.read(text)

	assert_object(parsed.value).is_null()
	assert_str(parsed.error).contains(reason)


func _write(text: String) -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var file: FileAccess = FileAccess.open(FILE, FileAccess.WRITE)
	file.store_string(text)
	file.close()
