extends DeviceSettings
## Stands in for the player's device, so a test says what it answers. One line puts it in place, and
## the real one is back by itself after the test. PLAT-11.
##
## [codeblock]
## var _device: PretendDevice
##
## func before_test() -> void:
##     _device = PretendDevice.put_in_place(self)
##
## func test_something_with_reduced_motion() -> void:
##     _device.is_motion_reduced = true
## [/codeblock]

const PretendDevice := preload("res://tests/scenes/core/data/settings/pretend_device.gd")

var is_motion_reduced: bool = false
var spoken: StringName = &"en"


func reduces_motion() -> bool:
	return is_motion_reduced


func language() -> StringName:
	return spoken


## Puts a new one in place of the device until the test of [param suite] under way is over.
static func put_in_place(suite: GdUnitTestSuite) -> PretendDevice:
	var pretend := PretendDevice.new()
	Settings.device = pretend
	suite.auto_free(Restorer.new())
	return pretend


## Puts the real device back as the suite frees it.
class Restorer:
	extends Object

	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE:
			Settings.device = DeviceSettings.new()
