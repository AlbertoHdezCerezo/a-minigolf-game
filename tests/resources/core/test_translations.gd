extends GdUnitTestSuite
## The texts the player reads are kept in one file per language, and scenes and code name
## them by key: the project loads every language file, every key has a text and is used,
## every key used has a text, and every file of the game holds keys, not words, unless it is
## exempt.

const FOLDER: String = "res://resources/core/translations/"
## The language the others are written from.
const SOURCE: String = "res://resources/core/translations/en.po"
const LOADED: String = "internationalization/locale/translations"
const LANGUAGE_FILE: String = "po"
## Where a key can be used.
const FOLDERS: Array[String] = ["res://scenes/", "res://lib/", "res://utils/", "res://resources/"]
const KINDS: Array[String] = ["gd", "tscn", "tres", "json"]
## The first word of a key: the part of the game its text is read in.
const AREAS: Array[String] = ["editor", "hud", "menu", "pause", "sky", "tile", "ui"]
## The folders and files that can hold words. Every other one holds keys, a new one too:
## one is added here only when no player reads its words, and says why.
const EXEMPT: Array[String] = [
	# Tools of development.
	"res://scenes/debug/",
	# Names a person can change and copy, kept as they were given.
	"res://resources/core/biomes/",
	"res://resources/core/courses/",
	"res://resources/core/holes/",
	"res://resources/core/levels/",
	# Names only a developer reads, in the preview.
	"res://resources/core/soundscapes/",
	# Samples, until the levels bring their own names.
	"res://resources/core/menu/sample_levels.tres",
	# Why a file is refused, which is told to the programmer.
	"res://scenes/core/world/biome/biome_file_watcher.gd",
	"res://scenes/core/world/colour_palette/colour_palette_format.gd",
	"res://scenes/core/play/course/course_format.gd",
	"res://scenes/core/world/hole_data/hole_format.gd",
	"res://scenes/core/play/level/level_format.gd",
	"res://scenes/core/play/level_game_mode/level_game_mode_format.gd",
	"res://scenes/core/play/progress/course_progress_format.gd",
	"res://lib/soundscape/music_layer.gd",
	"res://lib/soundscape/recording_layer.gd",
	"res://lib/soundscape/soundscape_format.gd",
	"res://lib/storage/config_values.gd",
	# A warning in the editor of Godot, and a name made from the name of a class.
	"res://lib/contact_sound/contact_sound_source.gd",
	"res://utils/resources/editable_config.gd",
]
## A key: a part of the game, then words with dots between them.
const KEY: String = "(?:%s)(?:\\.[a-z0-9_]+)+"
## A property of a scene or a resource, with all of its value. Left out: the name of a key
## of the keyboard, written as it is on the key; names nothing shows; the kind of an animation's
## track; and code.
const PROPERTY: String = (
	"(?ms)^(?!(?:hint_key|resource_name|autoplay|wall_variants|code|tracks/[0-9]+/type) )"
	+ "[a-z0-9_/]+ = "
	+ "(.*?)(?=^[a-z0-9_/]+ = |^\\[|\\z)"
)
## Where texts can be, in each kind of file.
const TEXTS: Dictionary[String, String] = {
	"tscn": PROPERTY,
	"tres": PROPERTY,
	"gd": "(?m)^(?!\\s*#)(.*[\"'].*)$",
	"json": '"name": ("[^"]*")',
}
## A call whose texts no player reads: told to the programmer, shown by the inspector, or
## the name of a type or a node. On any number of lines.
const NOT_SHOWN: String = (
	"(?:\\b(?:push_error|push_warning|assert|refused|find_children"
	+ "|NodePath|ExtResource|SubResource)"
	+ "|@export_(?:group|subgroup|category|enum|flags|tool_button))"
	+ "(\\((?:[^()\"']|\"(?:[^\"\\\\]|\\\\.)*\"|'[^'\\n]*'|(?1))*\\))"
)
## The name of a value in a dictionary of a scene or a resource, such as an animation's keys.
const NAME_OF_A_VALUE: String = '&?"\\w+":'
const QUOTED: String = "(?s)[&^]?(?:\"(?:[^\"\\\\]|\\\\.)*\"|'(?:[^'\\\\]|\\\\.)*')"
## What makes a text words. A script also quotes names and paths, so there it is two words
## or more, or one with a capital that is not a StringName: a node is named &"Ball".
const WORDS: String = "(?s)^[\"'](?!res://)(.*\\p{L}.*)[\"']$"
const WORDS_IN_SCRIPT: String = (
	"(?s)^(?:[&^]?[\"'](.*\\p{L} \\p{L}.*)[\"']"
	+ "|[\"'](\\p{Lu}\\p{Ll}+(?:[^\\p{L}\\p{N}_/].*)?)[\"'])$"
)


func test_the_project_loads_every_language_file() -> void:
	var files: Array[String] = []
	for file: String in DirAccess.get_files_at(FOLDER):
		if file.get_extension() == LANGUAGE_FILE:
			files.append(FOLDER + file)
	var loaded: PackedStringArray = ProjectSettings.get_setting(LOADED)

	assert_array(Array(loaded)).contains_exactly_in_any_order(files)


func test_every_key_starts_with_a_part_of_the_game_and_has_a_text() -> void:
	var source: Translation = load(SOURCE)
	var key := RegEx.create_from_string("^%s$" % _key())

	for name: StringName in source.get_message_list():
		(
			assert_bool(key.search(name) != null)
			. override_failure_message('"%s" is not a key like "hud.guide.aim"' % name)
			. is_true()
		)
		(
			assert_str(source.get_message(name))
			. override_failure_message('"%s" has no text' % name)
			. is_not_empty()
		)


func test_every_key_is_used() -> void:
	var used: Dictionary[String, bool] = _keys_used()

	for name: StringName in _keys():
		(
			assert_bool(used.has(name))
			. override_failure_message('"%s" is used by no script, scene or resource' % name)
			. is_true()
		)


func test_every_key_used_has_a_text() -> void:
	var keys: Array[String] = _keys()

	for name: String in _keys_used():
		(
			assert_bool(keys.has(name))
			. override_failure_message('"%s" is used, and %s has no such key' % [name, SOURCE])
			. is_true()
		)


func test_every_file_holds_keys_not_words_unless_it_is_exempt() -> void:
	var keys: Array[String] = _keys()

	for path: String in _files():
		if EXEMPT.any(path.begins_with):
			continue
		for words: String in _words_in(path):
			(
				assert_bool(keys.has(words))
				. override_failure_message('%s holds the words "%s"' % [path, words])
				. is_true()
			)


## The keys of the language the others are written from.
func _keys() -> Array[String]:
	var source: Translation = load(SOURCE)
	var keys: Array[String] = []
	keys.assign(source.get_message_list())
	return keys


## The keys the scripts, scenes and resources of the game name.
func _keys_used() -> Dictionary[String, bool]:
	var quoted_key := RegEx.create_from_string('"(%s)"' % _key())
	var used: Dictionary[String, bool] = {}
	for path: String in _files():
		for found: RegExMatch in quoted_key.search_all(FileAccess.get_file_as_string(path)):
			used[found.get_string(1)] = true
	return used


## The texts of [param path] to check: words and, in files other than scripts, keys too.
func _words_in(path: String) -> Array[String]:
	var kind: String = path.get_extension()
	var texts := RegEx.create_from_string(TEXTS[kind])
	var not_shown := RegEx.create_from_string(NOT_SHOWN)
	var quoted := RegEx.create_from_string(QUOTED)
	var worded := RegEx.create_from_string(WORDS_IN_SCRIPT if kind == "gd" else WORDS)
	var words: Array[String] = []
	var shown: String = not_shown.sub(FileAccess.get_file_as_string(path), "", true)
	if kind == "tscn" or kind == "tres":
		shown = RegEx.create_from_string(NAME_OF_A_VALUE).sub(shown, "", true)
	for part: RegExMatch in texts.search_all(shown):
		for text: RegExMatch in quoted.search_all(part.get_string(1)):
			var found: RegExMatch = worded.search(text.get_string())
			if found != null:
				words.append(found.get_string(1) + found.get_string(2))
	return words


func _key() -> String:
	return KEY % "|".join(AREAS)


## Every script, scene and resource a key can be used in.
func _files() -> Array[String]:
	var files: Array[String] = []
	var folders: Array[String] = FOLDERS.duplicate()
	while not folders.is_empty():
		var folder: String = folders.pop_back()
		for inner: String in DirAccess.get_directories_at(folder):
			folders.append(folder.path_join(inner))
		for file: String in DirAccess.get_files_at(folder):
			if KINDS.has(file.get_extension()):
				files.append(folder.path_join(file))
	return files
