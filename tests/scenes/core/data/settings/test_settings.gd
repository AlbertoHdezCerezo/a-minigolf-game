extends GdUnitTestSuite
## Settings: it answers what the device says at that moment, and a pretend device is gone once its
## test is over. The language is the one the player picked, or else that of the device, or English.
## What the player chooses is saved at once and is there the next time; a file that is missing or
## cannot be read counts as a new player's, and is set aside before another takes its place.
## PLAT-11, PLAT-12, SAVE-04, ARC-42.

const PretendDevice := preload("res://tests/scenes/core/data/settings/pretend_device.gd")
const PretendSettings := preload("res://tests/scenes/core/data/settings/pretend_settings.gd")
const FOLDER: String = "user://test_settings"
const FILE: String = FOLDER + "/player.json"
const MUSIC: PlayerSettings.Sound = PlayerSettings.Sound.MUSIC
const NATURE: PlayerSettings.Sound = PlayerSettings.Sound.NATURE


func test_it_follows_the_device_when_its_setting_changes() -> void:
	var device: PretendDevice = PretendDevice.put_in_place(self)
	assert_bool(Settings.reduces_motion()).is_false()

	device.is_motion_reduced = true
	assert_bool(Settings.reduces_motion()).is_true()

	device.is_motion_reduced = false
	assert_bool(Settings.reduces_motion()).is_false()


func test_the_language_is_the_one_picked_or_that_of_the_device_or_english(
	spoken: StringName,
	picked: StringName,
	expected: StringName,
	_test_parameters := [
		[&"de", &"", &"de"],
		[&"ja", &"", &"en"],
		[&"de", &"fr", &"fr"],
	]
) -> void:
	PretendSettings.put_in_place(self, FOLDER)
	PretendDevice.put_in_place(self).spoken = spoken

	Settings.saved.language = picked

	assert_str(Settings.language()).is_equal(expected)


## The one before left its pretend device to the suite.
func test_the_real_device_is_back_after_a_test() -> void:
	assert_object(Settings.device).is_not_instanceof(PretendDevice)


func test_what_was_chosen_is_there_the_next_time() -> void:
	PretendSettings.put_in_place(self, FOLDER)
	Settings.saved.set_volume(MUSIC, 2)
	Settings.saved.language = &"de"

	PretendSettings.start_again(FOLDER)

	assert_int(Settings.saved.get_volume(MUSIC)).is_equal(2)
	assert_int(Settings.saved.get_volume(NATURE)).is_equal(PlayerSettings.FULL_VOLUME)
	assert_str(Settings.saved.language).is_equal("de")


func test_each_change_is_saved_at_once() -> void:
	PretendSettings.put_in_place(self, FOLDER)

	Settings.saved.set_volume(MUSIC, 2)
	assert_int(PretendSettings.read(FOLDER).get_volume(MUSIC)).is_equal(2)

	Settings.saved.language = &"de"
	assert_str(PretendSettings.read(FOLDER).language).is_equal("de")


func test_asking_writes_nothing() -> void:
	PretendSettings.put_in_place(self, FOLDER)
	var text: String = '{"version": 1, "volumes": {"music": 3}}'
	_write(text)

	assert_int(Settings.saved.get_volume(MUSIC)).is_equal(3)
	assert_int(Settings.saved.get_volume(NATURE)).is_equal(PlayerSettings.FULL_VOLUME)

	assert_str(FileAccess.get_file_as_string(FILE)).is_equal(text)


func test_a_file_that_cannot_be_read_is_a_new_player_and_is_kept_aside() -> void:
	PretendSettings.put_in_place(self, FOLDER)
	_write("not the settings")

	assert_int(Settings.saved.get_volume(MUSIC)).is_equal(PlayerSettings.FULL_VOLUME)
	Settings.saved.set_volume(MUSIC, 1)

	assert_int(PretendSettings.read(FOLDER).get_volume(MUSIC)).is_equal(1)
	assert_str(FileAccess.get_file_as_string(FILE + FileLibrary.SET_ASIDE)).is_equal(
		"not the settings"
	)


func _write(text: String) -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var file: FileAccess = FileAccess.open(FILE, FileAccess.WRITE)
	file.store_string(text)
	file.close()
