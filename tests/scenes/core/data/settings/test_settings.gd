extends GdUnitTestSuite
## Settings: it answers what the device says at that moment, and a pretend device is gone once its
## test is over. PLAT-11.

const PretendDevice := preload("res://tests/scenes/core/data/settings/pretend_device.gd")


func test_it_follows_the_device_when_its_setting_changes() -> void:
	var device: PretendDevice = PretendDevice.put_in_place(self)
	assert_bool(Settings.reduces_motion()).is_false()

	device.is_motion_reduced = true
	assert_bool(Settings.reduces_motion()).is_true()

	device.is_motion_reduced = false
	assert_bool(Settings.reduces_motion()).is_false()


## The one before left its pretend device to the suite.
func test_the_real_device_is_back_after_a_test() -> void:
	assert_object(Settings.device).is_not_instanceof(PretendDevice)
