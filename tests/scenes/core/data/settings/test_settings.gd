extends GdUnitTestSuite
## Settings: it answers what the device says at that moment, and a pretend device is gone once its
## test is over. The language is the one the player picked, or else that of the device, or English.
## PLAT-11, PLAT-12.

const PretendDevice := preload("res://tests/scenes/core/data/settings/pretend_device.gd")
const PretendSettings := preload("res://tests/scenes/core/data/settings/pretend_settings.gd")
const FOLDER: String = "user://test_settings"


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
