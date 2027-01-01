extends RefCounted
## Gives a test settings of its own, saved in a folder of its own, so the player's are never
## touched. One line puts them in place, and the real ones are back by themselves after the test.
## SAVE-04.
##
## [codeblock]
## PretendSettings.put_in_place(self, "user://test_settings_page")
## Settings.saved.set_volume(PlayerSettings.Sound.MUSIC, 2)
## [/codeblock]

const SavedFolder := preload("res://tests/utils/scripts/saved_folder.gd")


## Puts new ones in place, saved in [param folder], until the test of [param suite] under way is
## over. The folder goes with them.
static func put_in_place(suite: GdUnitTestSuite, folder: String) -> void:
	SavedFolder.remove(folder)
	Settings.saved = SavedSettings.new(folder)
	var restorer := Restorer.new()
	restorer.folder = folder
	suite.auto_free(restorer)


## Puts the real ones back as the suite frees it.
class Restorer:
	extends Object

	var folder: String

	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE:
			SavedFolder.remove(folder)
			Settings.saved = SavedSettings.new()
