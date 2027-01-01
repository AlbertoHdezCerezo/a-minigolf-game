extends GdUnitTestSuite
## The game in each of its languages: every text the player reads is there, with the same gaps for
## numbers and its plural; what only the level editor shows stays in English; and the words fit
## where they are. PLAT-12.

const MadeLevels := preload("res://tests/utils/scripts/made_levels.gd")
const FOLDER: String = "res://resources/core/translations/"
const SOURCE: StringName = &"en"
## The first word of the keys the player reads.
const AREAS: Array[String] = ["hud", "menu", "pause", "result"]
const GAP: String = "\\{\\w+\\}"
## Everything with words on it that the player sees.
const SCENES: Array[PackedScene] = [
	preload("res://scenes/core/menu/menu_loop/menu_loop.tscn"),
	preload("res://scenes/core/play/pause_loop/pause_loop.tscn"),
	preload("res://scenes/core/play/result_loop/result_loop.tscn"),
]
const LEVEL_NOTE: PackedScene = preload(
	"res://scenes/core/menu/single_hole_page/level_note_print.tscn"
)
const SCORE_NOTE: PackedScene = preload("res://scenes/core/play/pause_loop/score_note_print.tscn")
const RESULT_PAGE: PackedScene = preload(
	"res://scenes/core/play/result_loop/result_page_print.tscn"
)
## Words this much smaller than in English are too small to read.
const SMALLEST_SHARE: float = 0.6

var _locale_before: String


func before_test() -> void:
	_locale_before = TranslationServer.get_locale()


func after_test() -> void:
	TranslationServer.set_locale(_locale_before)


func test_each_language_the_player_can_pick_has_a_file() -> void:
	for language: StringName in PlayerSettings.LANGUAGES:
		assert_str(_texts_in(language).locale).is_equal(language)


func test_each_has_every_text_the_player_reads_and_no_other() -> void:
	var keys: Array[String] = _keys()
	for language: StringName in _others():
		var translation: Translation = _texts_in(language)
		assert_array(Array(translation.get_message_list())).contains_exactly_in_any_order(keys)
		for key: String in keys:
			(
				assert_str(translation.get_message(key))
				. override_failure_message('"%s" has no text in %s' % [key, language])
				. is_not_empty()
			)


func test_each_text_has_the_gaps_and_the_lines_of_the_english_one() -> void:
	for language: StringName in _others():
		for key: String in _keys():
			for count: int in [1, 2]:
				var english: String = _text(SOURCE, key, count)
				var text: String = _text(language, key, count)
				(
					assert_array(_gaps_in(text))
					. override_failure_message('"%s" in %s has other gaps' % [key, language])
					. contains_exactly_in_any_order(_gaps_in(english))
				)
				(
					assert_int(text.count("\n"))
					. override_failure_message('"%s" in %s has other lines' % [key, language])
					. is_equal(english.count("\n"))
				)


func test_one_shot_and_more_are_said_differently() -> void:
	for language: StringName in PlayerSettings.LANGUAGES:
		assert_str(_text(language, "menu.shots", 1)).is_not_equal(_text(language, "menu.shots", 2))


func test_what_the_editor_shows_stays_in_english() -> void:
	TranslationServer.set_locale("de")

	assert_str(tr("editor.hud.undo")).is_equal(_texts_in(SOURCE).get_message("editor.hud.undo"))


func test_the_fitted_words_of_each_screen_fit_in_every_language() -> void:
	var labels: Array[FittedLabel] = []
	for scene: PackedScene in SCENES:
		var shown: Node = auto_free(scene.instantiate())
		add_child(shown)
		labels.append_array(_labels_in(shown))
	assert_array(labels).is_not_empty()

	for language: StringName in PlayerSettings.LANGUAGES:
		TranslationServer.set_locale(language)
		_assert_fit(labels, language)


## They are written one over another, so each has to fit anew.
func test_what_the_note_of_a_level_says_fits_in_every_language() -> void:
	var played := LevelRecord.new()
	played.add(LevelResult.new(88, 754.0, true, 12620))
	var level: Level = MadeLevels.level(&"one", "One")
	var listings: Array[LevelListing] = [
		LevelListing.new(level),
		LevelListing.new(MadeLevels.level(&"one", "One", true)),
		LevelListing.new(level, played),
	]
	for language: StringName in PlayerSettings.LANGUAGES:
		TranslationServer.set_locale(language)
		var note: LevelNotePrint = auto_free(LEVEL_NOTE.instantiate())
		add_child(note)
		var scores: ScoreNotePrint = auto_free(SCORE_NOTE.instantiate())
		add_child(scores)
		scores.show_results(played.best)
		for listing: LevelListing in listings:
			note.show_level(listing)
			_assert_fit(_labels_in(note) + _labels_in(scores), language)


func test_why_a_level_was_failed_fits_in_every_language() -> void:
	for language: StringName in PlayerSettings.LANGUAGES:
		TranslationServer.set_locale(language)
		var page: ResultPagePrint = auto_free(RESULT_PAGE.instantiate())
		add_child(page)
		for words: String in ["result.out_of_shots", "result.out_of_time"]:
			page.open(ResultTimeline.new(null, null, page.config), false, words)
			_assert_fit(_labels_in(page), language)


func _labels_in(shown: Node) -> Array[FittedLabel]:
	var labels: Array[FittedLabel] = []
	labels.assign(shown.find_children("*", "FittedLabel", true, false))
	return labels


func _assert_fit(labels: Array[FittedLabel], language: StringName) -> void:
	for label: FittedLabel in labels:
		var of: String = '"%s" in %s' % [label.text, language]
		(
			assert_float(label.get_minimum_size().x)
			. override_failure_message("%s does not fit" % of)
			. is_less_equal(ceilf(label.room))
		)
		(
			assert_float(float(label.get_theme_font_size(&"font_size")) / label.full_size)
			. override_failure_message("%s is too small to read" % of)
			. is_greater_equal(SMALLEST_SHARE)
		)


func _others() -> Array[StringName]:
	return PlayerSettings.LANGUAGES.filter(
		func(language: StringName) -> bool: return language != SOURCE
	)


func _texts_in(language: StringName) -> Translation:
	return load(FOLDER + language + ".po")


## The keys of what the player reads.
func _keys() -> Array[String]:
	var keys: Array[String] = []
	for key: String in _texts_in(SOURCE).get_message_list():
		if key.get_slice(".", 0) in AREAS:
			keys.append(key)
	return keys


## Returns the text of [param key] for [param count] things, when it says how many.
func _text(language: StringName, key: String, count: int) -> String:
	var translation: Translation = _texts_in(language)
	if key == "menu.shots":
		return translation.get_plural_message(key, key, count)
	return translation.get_message(key)


func _gaps_in(text: String) -> Array[String]:
	var gaps: Array[String] = []
	for found: RegExMatch in RegEx.create_from_string(GAP).search_all(text):
		gaps.append(found.get_string())
	return gaps
