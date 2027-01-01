extends GdUnitTestSuite
## GameLanguage: the game starts in the language the settings say, and follows them when the player
## picks another. PLAT-12, ARC-42.

const PretendDevice := preload("res://tests/scenes/core/data/settings/pretend_device.gd")
const PretendSettings := preload("res://tests/scenes/core/data/settings/pretend_settings.gd")
const FOLDER: String = "user://test_game_language"

var _device: PretendDevice
var _locale_before: String


func before_test() -> void:
	_locale_before = TranslationServer.get_locale()
	_device = PretendDevice.put_in_place(self)
	PretendSettings.put_in_place(self, FOLDER)


func after_test() -> void:
	TranslationServer.set_locale(_locale_before)


func test_a_new_player_starts_in_the_language_of_their_device() -> void:
	_device.spoken = &"de"

	_start()

	assert_str(tr("menu.settings.title")).is_equal("Einstellungen")


func test_a_player_who_picked_one_starts_in_it() -> void:
	_device.spoken = &"de"
	Settings.saved.language = &"it"

	_start()

	assert_str(tr("menu.settings.title")).is_equal("Impostazioni")


func test_the_words_change_as_the_player_picks_another() -> void:
	_start()

	Settings.saved.language = &"fr"

	assert_str(tr("menu.settings.title")).is_equal("Réglages")


func _start() -> void:
	var language: GameLanguage = auto_free(GameLanguage.new())
	add_child(language)
