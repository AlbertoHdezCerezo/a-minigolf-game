extends RefCounted
## Gives a test settings of its own, saved in a folder of its own, so the player's are never
## touched. One line puts them in place, and the real ones are back by themselves after the test.
## SAVE-04.
##
## [codeblock]
## PretendSettings.put_in_place(self, "user://test_settings_page")
## Settings.saved.set_volume(PlayerSettings.Sound.MUSIC, 2)
## [/codeblock]

const PretendSettings := preload("res://tests/scenes/core/data/settings/pretend_settings.gd")
const SavedFolder := preload("res://tests/utils/scripts/saved_folder.gd")

static var _real: FileLibrary


## Puts new ones in place, saved in [param folder], until the test of [param suite] under way is
## over. The folder goes with them.
static func put_in_place(suite: GdUnitTestSuite, folder: String) -> void:
	SavedFolder.remove(folder)
	if _real == null:
		_real = Settings.files
	_keep_in(folder)
	var restorer := Restorer.new()
	restorer.folder = folder
	suite.auto_free(restorer)


## Returns what is in the file of the settings in [param folder].
static func read(folder: String) -> PlayerSettings:
	return PlayerSettings.store.load_from(folder.path_join("player.json")).value


## Forgets the settings in place, and reads those saved in [param folder] again, as the game does
## the next time it starts.
static func start_again(folder: String) -> void:
	_keep_in(folder)


static func _keep_in(folder: String) -> void:
	Settings.files = FileLibrary.new(PlayerSettings.store, PackedStringArray([folder]))


## Puts the real ones back as the suite frees it.
class Restorer:
	extends Object

	var folder: String

	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE:
			SavedFolder.remove(folder)
			Settings.files = PretendSettings._real
